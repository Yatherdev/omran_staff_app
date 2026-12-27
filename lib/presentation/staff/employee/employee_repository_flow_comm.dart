part of 'employee_repository.dart';

// ---------------------------------------------------------------------------
// Order flow provider (contract + payments + delivery)
// ---------------------------------------------------------------------------

class OrderFlow {
  const OrderFlow({
    required this.contract,
    required this.payments,
    required this.proofs,
    required this.delivery,
    required this.depositPercent,
  });
  final Map<String, dynamic>? contract;
  final List<Map<String, dynamic>> payments;
  final List<Map<String, dynamic>> proofs;
  final Map<String, dynamic>? delivery;
  final int depositPercent;
}

final orderFlowProvider =
    FutureProvider.family<OrderFlow, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  ref.watch(staffMoneyTickProvider);
  final client = Supabase.instance.client;
  final results = await Future.wait<dynamic>([
    client.from('order_contracts').select().eq('request_id', orderId).maybeSingle(),
    client.from('order_payments').select().eq('request_id', orderId),
    client.from('deliveries').select().eq('request_id', orderId).maybeSingle(),
    client.from('app_config').select('value').eq('key', 'payment_deposit_percent').maybeSingle(),
  ]);
  var deposit = 40;
  try {
    final v = results[3];
    if (v is Map && v['value'] != null) {
      deposit = int.tryParse(v['value'].toString().replaceAll('"', '')) ?? 40;
    }
  } catch (_) {}
  // payment_proofs has no request_id — filter via payment ids
  final payIds = [
    for (final p in results[1] as List) (p as Map)['id'] as String,
  ];
  final proofs = payIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final p in await client
              .from('payment_proofs')
              .select()
              .inFilter('payment_id', payIds)
              .order('created_at', ascending: false) as List)
            Map<String, dynamic>.from(p as Map),
        ];
  return OrderFlow(
    contract: results[0] as Map<String, dynamic>?,
    payments: [for (final p in results[1] as List) Map<String, dynamic>.from(p as Map)],
    proofs: proofs,
    delivery: results[2] as Map<String, dynamic>?,
    depositPercent: deposit,
  );
});

/// محادثة عامة من غير طلب (type='general') — بتتقري بالمعرف مباشرة.
final generalConversationProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, convId) async {
  ref.watch(authStateProvider);
  ref.watch(staffChatTickProvider);
  final client = Supabase.instance.client;
  final conv = await client
      .from('conversations')
      .select('id, status, rating, rated_at, request_id')
      .eq('id', convId)
      .maybeSingle()
      .timeout(const Duration(seconds: 10));
  if (conv == null) return null;
  final msgs = await client
      .from('messages')
      .select(
          'id, sender_id, kind, body, media_path, internal, created_at, read_at')
      .eq('conversation_id', convId)
      .order('created_at')
      .timeout(const Duration(seconds: 10));
  return {'id': convId, 'status': conv['status'], 'messages': msgs};
});

// ---------------------------------------------------------------------------
// Conversation / complaints / notifications providers
// ---------------------------------------------------------------------------
/// Conversation for a request (type='request'), created lazily.
final requestConversationProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffChatTickProvider);
  final client = Supabase.instance.client;
  var conv = await client
      .from('conversations')
      .select('id, status, rating, rated_at')
      .eq('request_id', orderId)
      .eq('type', 'request')
      .maybeSingle().timeout(const Duration(seconds: 10));
  if (conv == null) {
    // الـRPC بيرجع uuid (نص)، مش صف — تحويله لـMap كان بيوقع الشات.
    final created = await client.rpc('ensure_request_conversation',
        params: {'p_request_id': orderId}).timeout(const Duration(seconds: 10));
    if (created == null) return null;
    conv = {'id': created.toString(), 'status': 'open'};
  }
  if (conv['id'] == null) return null;
  final id = conv['id'].toString();
  final msgs = await client
      .from('messages')
      .select('id, sender_id, kind, body, media_path, internal, created_at, '
          'read_at')
      .eq('conversation_id', id)
      .order('created_at').timeout(const Duration(seconds: 10));
  return {'id': id, 'status': conv['status'], 'messages': msgs};
});

/// رد الموظف في محادثة الطلب.
///
/// الموظف عنده صلاحية `messages_staff` على جدول `messages` (is_staff)،
/// فبنكتب صف واحد بالجسم والنوع 'text'، والرسالة مش داخلية.
Future<void> sendStaffMessage({
  required String conversationId,
  required String body,
}) async {
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) {
    throw StateError('مش مسجل دخول');
  }
  await client.from('messages').insert({
    'conversation_id': conversationId,
    'sender_id': uid,
    'kind': 'text',
    'body': body,
    'internal': false,
  }).timeout(const Duration(seconds: 10));
}

/// E-24: محادثة واحدة لكل طلب (مش لكل شخص).
///
/// كل صف طلب: رقمه واسمه، العميل، الخبير المسؤول، آخر رسالة، وعدد رسايل
/// العميل اللي لسه مقروءتش. الرسايل الداخلية مش محسوبة ولا بتظهر.
final employeeConversationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffChatTickProvider);
  final client = Supabase.instance.client;
  final reqs = await client
      .from('requests')
      .select('id, order_number, status, customer_id, assigned_expert_id, '
          'created_at, categories(name_ar)')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .timeout(const Duration(seconds: 10));
  final rows = [for (final r in reqs as List) Map<String, dynamic>.from(r as Map)];
  if (rows.isEmpty) return const [];
  final ids = [for (final r in rows) r['id'] as String];

  final convs = await client
      .from('conversations')
      .select('id, request_id, status, updated_at')
      .inFilter('request_id', ids)
      .eq('type', 'request')
      .order('updated_at', ascending: false)
      .timeout(const Duration(seconds: 10));
  final convByRequest = <String, Map<String, dynamic>>{};
  for (final c in convs as List) {
    final m = Map<String, dynamic>.from(c as Map);
    convByRequest[m['request_id'] as String] = m;
  }

  // أسماء العملاء والخبراء في قراءة واحدة لكل نوع.
  final peopleIds = <String>{
    for (final r in rows)
      if (r['customer_id'] != null) r['customer_id'] as String,
    for (final r in rows)
      if (r['assigned_expert_id'] != null) r['assigned_expert_id'] as String,
  };
  final names = <String, String>{};
  if (peopleIds.isNotEmpty) {
    final profiles = await client
        .from('profiles')
        .select('id, full_name')
        .inFilter('id', peopleIds.toList())
        .timeout(const Duration(seconds: 10));
    for (final p in profiles as List) {
      final m = p as Map;
      final name = (m['full_name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) names[m['id'] as String] = name;
    }
  }

  // آخر رسالة وعدد غير المقروء لكل محادثة في قراءتين بدل قراءتين لكل طلب.
  final custOfConv = <String, String?>{};
  for (final r in rows) {
    final conv = convByRequest[r['id']];
    if (conv == null) continue;
    custOfConv[conv['id'] as String] = r['customer_id'] as String?;
  }
  final lastByConv = <String, Map<String, dynamic>>{};
  final unreadByConv = <String, int>{};
  if (custOfConv.isNotEmpty) {
    final msgs = await client
        .from('messages')
        .select('conversation_id, body, created_at, kind, internal, '
            'sender_id, read_at')
        .inFilter('conversation_id', custOfConv.keys.toList())
        .order('created_at', ascending: false)
        .limit(2000)
        .timeout(const Duration(seconds: 10));
    for (final m in msgs as List) {
      final row = m as Map;
      final cid = row['conversation_id'] as String;
      if (row['internal'] != true) {
        lastByConv.putIfAbsent(
            cid, () => Map<String, dynamic>.from(row));
      }
      if (row['read_at'] == null &&
          custOfConv[cid] != null &&
          row['sender_id'] == custOfConv[cid]) {
        unreadByConv[cid] = (unreadByConv[cid] ?? 0) + 1;
      }
    }
  }

  // المحادثات العامة (من غير طلب) بتظهر مع الطلبات، ومكتوب عليها استفسار عام.
  final generalConvs = await client
      .from('conversations')
      .select('id, status, updated_at, customer_id')
      .eq('type', 'general')
      .order('updated_at', ascending: false)
      .limit(100)
      .timeout(const Duration(seconds: 10));
  final generalRows = [
    for (final c in generalConvs as List) Map<String, dynamic>.from(c as Map),
  ];
  final generalNames = <String, String>{};
  if (generalRows.isNotEmpty) {
    final generalMsgs = await client
        .from('messages')
        .select(
            'conversation_id, body, kind, created_at, read_at, sender_id, internal')
        .inFilter('conversation_id', [for (final c in generalRows) c['id']])
        .order('created_at', ascending: false)
        .limit(500)
        .timeout(const Duration(seconds: 10));
    final custOfGeneral = {
      for (final c in generalRows) c['id'] as String: c['customer_id']?.toString(),
    };
    for (final m in generalMsgs as List) {
      final row = m as Map;
      if (row['internal'] == true) continue;
      final cid = row['conversation_id'] as String;
      lastByConv.putIfAbsent(cid, () => Map<String, dynamic>.from(row));
      // غير المقروء في المحادثة العامة كمان، مش صفر دايمًا.
      if (row['read_at'] == null &&
          custOfGeneral[cid] != null &&
          row['sender_id'] == custOfGeneral[cid]) {
        unreadByConv[cid] = (unreadByConv[cid] ?? 0) + 1;
      }
    }
    final custs = [
      for (final c in generalRows)
        if (c['customer_id'] != null) c['customer_id'] as String,
    ];
    if (custs.isNotEmpty) {
      final profiles = await client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', custs)
          .timeout(const Duration(seconds: 10));
      for (final p in profiles as List) {
        final m = p as Map;
        generalNames[m['id'] as String] = m['full_name']?.toString() ?? '';
      }
    }
  }

  final out = <Map<String, dynamic>>[];
  for (final c in generalRows) {
    final last = lastByConv[c['id']];
    final customerId = c['customer_id']?.toString();
    out.add({
      'id': c['id'],
      'request_id': null,
      'status': c['status'],
      'updated_at': c['updated_at'],
      'order_number': 'استفسار عام',
      'order_title': 'استفسار عام',
      'order_status': null,
      'customer_name': customerId == null ? null : generalNames[customerId],
      'expert_name': null,
      'last_body': last?['body'],
      'last_kind': last?['kind'],
      'last_at': last?['created_at'],
      'unread': unreadByConv[c['id']] ?? 0,
      'is_general': true,
    });
  }
  for (final r in rows) {
    final conv = convByRequest[r['id']];
    if (conv == null) continue; // طلب لسه مفتحش محادثة
    final conversationId = conv['id'] as String;
    final customerId = r['customer_id'] as String?;
    final last = lastByConv[conversationId];

    out.add({
      'id': conversationId,
      'request_id': r['id'],
      'status': conv['status'],
      'updated_at': conv['updated_at'],
      'order_number': r['order_number'],
      'order_title': (r['categories'] as Map?)?['name_ar'] ?? 'طلب',
      'order_status': r['status'],
      'customer_name': customerId == null ? null : names[customerId],
      'expert_name': r['assigned_expert_id'] == null
          ? null
          : names[r['assigned_expert_id'] as String],
      'last_body': last?['body'],
      'last_kind': last?['kind'],
      'last_at': last?['created_at'],
      'unread': unreadByConv[conversationId] ?? 0,
    });
  }
  return out;
});

/// E-22: complaints on my orders.
final employeeComplaintsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('complaints')
      .select('id, kind, order_number, description, photo_paths, status, created_at, staff_note')
      .order('created_at', ascending: false)
      .limit(50).timeout(const Duration(seconds: 10));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

/// E-26: my notifications.
final employeeNotificationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return const [];
  final rows = await client
      .from('notifications')
      .select('id, type, payload, read_at, created_at')
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .limit(50).timeout(const Duration(seconds: 10));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

/// E-25: صندوق مهام الموظف — كل المهام المفتوحة من staff_list_tasks.
final employeeTasksProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .rpc('staff_list_tasks', params: {'p_status': 'open'})
      .timeout(const Duration(seconds: 10));
  final tasks = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  // staff_list_tasks بترجّع أعمدة tasks بس — مفيش order_number.
  // بنجيبه من requests زي مهام المدير، عشان الموظف يشوف رقم الطلب.
  final reqIds = [
    for (final t in tasks)
      if (t['request_id'] != null) t['request_id'] as String
  ];
  if (reqIds.isEmpty) return tasks;
  final reqs = await client
      .from('requests')
      .select('id, order_number')
      .inFilter('id', reqIds).timeout(const Duration(seconds: 10));
  final numOf = {
    for (final r in reqs as List) (r as Map)['id']: r['order_number']
  };
  return [
    for (final t in tasks) {...t, 'order_number': numOf[t['request_id']]},
  ];
});

/// يرجّع الطلب للعميل بسبب مكتوب. الطلب مايتلغيش: حالته بتبقى rejected،
/// والعميل بيشوف السبب ويعدّل ويبعت تاني.
Future<void> rejectEmployeeRequest(String requestId, String reason) async {
  await Supabase.instance.client.rpc<dynamic>('reject_request', params: {
    'p_request_id': requestId,
    'p_reason': reason,
  }).timeout(const Duration(seconds: 10));
}

/// يطلب مراجعة المدير على تسليم فيه باقي («staff_request_delivery_review»).
Future<void> staffRequestDeliveryReview({
  required String deliveryId,
  required double outstanding,
  required String authoriserId,
  required String reason,
}) {
  return Supabase.instance.client.rpc('staff_request_delivery_review', params: {
    'p_delivery_id': deliveryId,
    'p_outstanding_amount_egp': outstanding,
    'p_unpaid_authoriser': authoriserId,
    'p_unpaid_reason': reason,
  }).timeout(const Duration(seconds: 10));
}

/// القرار النهائي للموظف على تسليم فيه باقي («staff_decide_unpaid_delivery»).
Future<void> staffDecideUnpaidDelivery({
  required String deliveryId,
  required bool approve,
  String? reason,
}) {
  return Supabase.instance.client.rpc('staff_decide_unpaid_delivery', params: {
    'p_delivery_id': deliveryId,
    'p_decision': approve ? 'approved' : 'refused',
    'p_reason': approve ? null : reason,
  }).timeout(const Duration(seconds: 10));
}

/// ملاحظة مراجعة التسليم برصيد ناقص. المراجعة دي بقت للخبير: هو اللي
/// بيشوف الإثبات والفلوس، والإدارة بقت قراءة بس.
Future<void> staffReviewUnpaidDeliveryNote({
  required String deliveryId,
  required String notes,
}) {
  return Supabase.instance.client
      .rpc<void>('staff_review_unpaid_delivery', params: {
        'p_delivery_id': deliveryId,
        'p_notes': notes,
      })
      .timeout(const Duration(seconds: 10));
}

/// عدد صور مرحلة التسليم (`handover`) بس — دي اللي بتترفع من الموقع وقت
/// التسليم. صور التصنيع القديمة مش دليل تسليم.
final orderPhotoCountProvider =
    FutureProvider.family<int, String>((ref, orderId) async {
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final stages = await client
      .from('order_stages')
      .select('id')
      .eq('request_id', orderId)
      .eq('stage_key', 'handover')
      .timeout(const Duration(seconds: 10));
  final ids = [
    for (final s in stages as List)
      if (s is Map && s['id'] != null) s['id'].toString(),
  ];
  if (ids.isEmpty) return 0;
  final photos = await client
      .from('order_stage_photos')
      .select('id')
      .inFilter('stage_id', ids)
      .timeout(const Duration(seconds: 10));
  return (photos as List).length;
});

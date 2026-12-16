import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../staff_journey_v2.dart';
import '../staff_realtime.dart';

/// Employee data layer — every query the E-screens need, nothing else.
/// Reads show ALL submitted orders (no per-expert split — every expert
/// and customer-service agent sees the full board); «المنتهى» is the
/// same list with staff_first_action_at != null.
class EmployeeOrder {
  const EmployeeOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.categoryName,
    required this.areaText,
    required this.sizeText,
    required this.total,
    required this.paid,
    required this.status,
    required this.stageLabel,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.isLate,
    required this.daysLate,
    required this.staffFirstActionAt,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String customerName;
  final String categoryName;
  final String areaText;
  final String sizeText;
  final double total;
  final double paid;
  final String status;
  final String stageLabel;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final bool isLate;
  final int daysLate;
  final DateTime? staffFirstActionAt;
  final DateTime createdAt;

  double get remaining => total - paid;
  bool get untouched => staffFirstActionAt == null;
}

final employeeOrdersProvider = FutureProvider<List<EmployeeOrder>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return const [];

  final rows = await client
      .from('requests')
      .select('''
        id, order_number, status, category_id,
        size_mode, width_cm, depth_cm, height_cm, area_text,
        staff_first_action_at, created_at, submitted_at
      ''')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .limit(300)
      .timeout(const Duration(seconds: 20));

  if ((rows as List).isEmpty) return const [];
  final ids = [for (final r in rows) (r as Map)['id'] as String];

  // requests.customer_id wasn't selected — fetch it first so the
  // profiles lookup below uses real ids (an empty-string uuid would
  // make PostgREST reject the whole query).
  final custRows = await client
      .from('requests')
      .select('id, customer_id')
      .inFilter('id', ids).timeout(const Duration(seconds: 20));
  final custOf = {
    for (final r in custRows as List) (r as Map)['id']: (r as Map)['customer_id'],
  };
  final custIds = [
    for (final c in custOf.values)
      if (c is String && c.isNotEmpty) c,
  ];

  final results = await Future.wait([
    custIds.isEmpty
        ? Future.value(const <Map<String, dynamic>>[])
        : client.from('profiles').select('id, full_name, area').inFilter('id', custIds),
    client.from('categories').select('id, name_ar'),
    client.from('quotes').select('id, request_id, current_version_id'),
    client.from('quote_versions').select('id, quote_id, status, total'),
    client.from('order_payments')
        .select('request_id, amount_egp, state')
        .inFilter('request_id', ids),
    client.from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
    client.from('conversations')
        .select('id, request_id')
        .inFilter('request_id', ids)
        .eq('type', 'request'),
    client.from('order_stages')
        .select('request_id, stage_key, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client.from('production_stage_defs').select('key, name_ar'),
  ]);

  // آخر رسالة لكل محادثة من محادثات الطلبات المعروضة بس.
  final convIds = [
    for (final c in results[6] as List) (c as Map)['id'] as String,
  ];
  final msgRows = convIds.isEmpty
      ? const <Map<String, dynamic>>[]
      : [
          for (final m in await client
              .from('messages')
              .select('conversation_id, body, created_at')
              .inFilter('conversation_id', convIds)
              .order('created_at', ascending: false)
              .timeout(const Duration(seconds: 20)) as List)
            Map<String, dynamic>.from(m as Map),
        ];

  final profiles = {for (final p in results[0] as List) (p as Map)['id']: p};
  final cats = {for (final c in results[1] as List) (c as Map)['id']: c};
  final quotes = results[2] as List;
  final versions = results[3] as List;
  final quoteByRequest = <String, Map<String, dynamic>>{};
  for (final q in quotes) {
    final m = q as Map;
    final cur = versions.firstWhere(
      (v) => (v as Map)['id'] == m['current_version_id'],
      orElse: () => const {},
    );
    if (cur.isNotEmpty) quoteByRequest[m['request_id'] as String] = cur;
  }
  final paidByReq = <String, double>{};
  for (final p in results[4] as List) {
    final m = p as Map;
    if (m['state'] == 'paid') {
      paidByReq[m['request_id'] as String] =
          (paidByReq[m['request_id']] ?? 0) +
              ((m['amount_egp'] as num?)?.toDouble() ?? 0);
    }
  }
  final deliveryByReq = {
    for (final c in results[5] as List)
      (c as Map)['request_id'] as String:
          DateTime.tryParse('${(c as Map)['delivery_date']}'),
  };
  final convByReq = {
    for (final c in results[6] as List) (c as Map)['request_id']: (c as Map)['id'],
  };
  final lastMsgByConv = <String, Map<String, dynamic>>{};
  for (final mm in msgRows) {
    lastMsgByConv.putIfAbsent(mm['conversation_id'] as String, () => mm);
  }
  final stageByReq = <String, String>{};
  final stageNames = {
    for (final d in results[8] as List)
      (d as Map)['key']: (d as Map)['name_ar'],
  };
  for (final s in results[7] as List) {
    final m = s as Map;
    stageByReq.putIfAbsent(m['request_id'] as String, () {
      final name = stageNames[m['stage_key']];
      return name is String ? name : m['stage_key'] as String;
    });
  }

  final now = DateTime.now();
  final out = <EmployeeOrder>[];
  for (final r in rows as List) {
    final m = r as Map<String, dynamic>;
    final id = m['id'] as String;
    final custId = custOf[id];
    final cust = custId == null ? null : profiles[custId] as Map?;
    final catId = m['category_id'];
    final cat = catId == null ? null : cats[catId] as Map?;
    final q = quoteByRequest[id];
    final total = (q?['total'] as num?)?.toDouble() ?? 0;
    final due = deliveryByReq[id];
    final late = due != null &&
        due.isBefore(now) &&
        m['status'] != 'delivered';
    final convId = convByReq[id];
    final lastMsg = convId == null ? null : lastMsgByConv[convId];
    final w = (m['width_cm'] as num?)?.toDouble();
    final d = (m['depth_cm'] as num?)?.toDouble();
    final h = (m['height_cm'] as num?)?.toDouble();
    out.add(EmployeeOrder(
      id: id,
      orderNumber: m['order_number'] as String? ?? '',
      customerName: cust?['full_name'] as String? ?? '',
      categoryName: cat?['name_ar'] as String? ?? '',
      areaText: m['area_text'] as String? ?? '',
      sizeText: [w, d, h]
          .where((e) => e != null)
          .map((e) => e == e?.roundToDouble() ? '${e!.toInt()}' : '$e')
          .join(' × '),
      total: total,
      paid: paidByReq[id] ?? 0,
      status: m['status'] as String? ?? '',
      stageLabel: stageByReq[id] ?? '',
      lastMessage: lastMsg?['body'] as String? ?? '',
      lastMessageAt:
          DateTime.tryParse('${lastMsg?['created_at']}'),
      isLate: late,
      daysLate: late ? now.difference(due).inDays : 0,
      staffFirstActionAt:
          DateTime.tryParse('${m['staff_first_action_at']}'),
      createdAt:
          DateTime.tryParse('${m['submitted_at'] ?? m['created_at']}') ?? now,
    ));
  }
  return out;
});

/// صورة من طلب العميل جاية من request_photos.
class OrderPhoto {
  const OrderPhoto({
    required this.id,
    required this.path,
    required this.kind,
    this.note,
  });

  final String id;
  final String path;
  final String kind;
  final String? note;

  String get caption {
    final kindAr = switch (kind) {
      'place' => 'صورة المكان',
      'reference' => 'صورة مرجعية',
      'expert_request' => 'صورة من الفريق',
      _ => 'صورة',
    };
    final n = note?.trim() ?? '';
    return n.isEmpty ? kindAr : '$kindAr · $n';
  }
}

/// خامة/لون اختاره العميل.
class OrderMaterial {
  const OrderMaterial({
    required this.code,
    required this.nameAr,
    required this.manufacturerAr,
    this.note,
    this.sampleRequested = false,
  });

  final String code;
  final String nameAr;
  final String manufacturerAr;
  final String? note;
  final bool sampleRequested;

  String get label {
    final parts = [
      if (code.isNotEmpty) code,
      if (nameAr.isNotEmpty) nameAr,
      if (manufacturerAr.isNotEmpty) manufacturerAr,
    ];
    return parts.join(' · ');
  }
}

/// E-04/E-13 detail: one order with customer, category, photos,
/// contract, payments and stages.
class EmployeeOrderDetail {
  const EmployeeOrderDetail({
    required this.order,
    required this.phone,
    required this.widthCm,
    required this.depthCm,
    required this.heightCm,
    required this.notes,
    required this.contractSigned,
    required this.contractDate,
    required this.warrantyMonths,
    this.level,
    this.placeReady,
    this.budgetBand,
    this.needs = const [],
    this.priorities = const [],
    this.fieldGroups = const [],
    this.photos = const [],
    this.materials = const [],
    required this.stageSteps,
  });

  final EmployeeOrder order;
  final String phone;
  final double? widthCm;
  final double? depthCm;
  final double? heightCm;
  final String notes;
  final bool contractSigned;
  final String contractDate;
  final int? warrantyMonths;
  final String? level;
  final String? placeReady;
  final String? budgetBand;
  final List<String> needs;
  final List<String> priorities;
  final List<RequestFieldGroup> fieldGroups;
  final List<OrderPhoto> photos;
  final List<OrderMaterial> materials;
  int get photoCount => photos.length;
  final List<(String, String)> stageSteps; // (label, state)
}

final employeeOrderDetailProvider =
    FutureProvider.family<EmployeeOrderDetail, String>((ref, id) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('''
        id, order_number, status, customer_id, category_id,
        size_mode, width_cm, depth_cm, height_cm, area_text, notes,
        level, place_ready, budget_band, needs, priorities,
        staff_first_action_at, created_at, submitted_at, warranty_months,
        profiles!requests_customer_id_fkey(full_name, phone, area)
      ''')
      .eq('id', id)
      .single().timeout(const Duration(seconds: 20));

  final orders = await ref.watch(employeeOrdersProvider.future);
  EmployeeOrder order;
  try {
    order = orders.firstWhere((o) => o.id == id);
  } on StateError {
    // Order exists but isn't in the assigned list (e.g. opened from a
    // notification or follow-up feed) — synthesize a minimal row so the
    // detail screen still renders instead of crashing.
    final w = (req['width_cm'] as num?)?.toDouble();
    final d = (req['depth_cm'] as num?)?.toDouble();
    final h = (req['height_cm'] as num?)?.toDouble();
    order = EmployeeOrder(
      id: id,
      orderNumber: req['order_number'] as String? ?? '',
      customerName: '',
      categoryName: '',
      areaText: req['area_text'] as String? ?? '',
      sizeText: [w, d, h]
          .where((e) => e != null)
          .map((e) => e == e?.roundToDouble() ? '${e!.toInt()}' : '$e')
          .join(' × '),
      total: 0,
      paid: 0,
      status: req['status'] as String? ?? '',
      stageLabel: '',
      lastMessage: '',
      lastMessageAt: null,
      isLate: false,
      daysLate: 0,
      staffFirstActionAt: null,
      createdAt: DateTime.tryParse('${req['submitted_at'] ?? req['created_at']}') ?? DateTime.now(),
    );
  }

  final photoRows = await client
      .from('request_photos')
      .select('id, storage_path, kind, note, sort, created_at, room_id')
      .eq('request_id', id)
      .order('sort')
      .order('created_at')
      .timeout(const Duration(seconds: 20));
  final photos = [
    for (final r in photoRows as List)
      OrderPhoto(
        id: (r as Map)['id'] as String,
        path: r['storage_path'] as String? ?? '',
        kind: r['kind'] as String? ?? 'reference',
        note: r['note'] as String?,
      ),
  ].where((p) => p.path.isNotEmpty).toList();

  final contract = await client
      .from('order_contracts')
      .select('signed_at, delivery_date')
      .eq('request_id', id)
      .maybeSingle().timeout(const Duration(seconds: 20));

  final stages = await client
      .from('order_stages')
      .select('stage_key, created_at')
      .eq('request_id', id)
      .order('created_at').timeout(const Duration(seconds: 20));
  final defs = await client.from('production_stage_defs').select('key, name_ar').timeout(const Duration(seconds: 20));
  final names = {for (final d in defs as List) (d as Map)['key']: d['name_ar']};
  final done = {
    for (final s in stages as List) (s as Map)['stage_key'] as String?,
  };

  // Journey v2: measurement fields + bundle rooms (empty on old orders).
  final fieldValues = await client
      .from('request_field_values')
      .select('field_key, label_ar, value_cm, source, sort')
      .eq('request_id', id)
      .order('sort').timeout(const Duration(seconds: 20));
  final rooms = await client
      .from('request_rooms')
      .select('sort, category_id, categories(name_ar)')
      .eq('request_id', id)
      .order('sort').timeout(const Duration(seconds: 20));
  final fieldGroups = buildRequestFieldGroups(
    fieldValues as List, rooms as List);

  final materialRows = await client
      .from('request_material_choices')
      .select('id, note, sample_requested, '
          'material_colors(code, name_ar, manufacturers(name))')
      .eq('request_id', id)
      .timeout(const Duration(seconds: 20));
  final materials = [
    for (final r in materialRows as List)
      OrderMaterial(
        code: ((r as Map)['material_colors'] as Map?)?['code'] as String? ?? '',
        nameAr:
            (r['material_colors'] as Map?)?['name_ar'] as String? ?? '',
        manufacturerAr: ((r['material_colors'] as Map?)?['manufacturers']
                as Map?)?['name'] as String? ??
            '',
        note: r['note'] as String?,
        sampleRequested: r['sample_requested'] as bool? ?? false,
      ),
  ];

  List<String> strList(dynamic v) => [
        if (v is List)
          for (final e in v)
            if (e != null) e.toString(),
      ];

  final profile = req['profiles'] as Map<String, dynamic>?;
  return EmployeeOrderDetail(
    order: order,
    phone: profile?['phone'] as String? ?? '',
    widthCm: (req['width_cm'] as num?)?.toDouble(),
    depthCm: (req['depth_cm'] as num?)?.toDouble(),
    heightCm: (req['height_cm'] as num?)?.toDouble(),
    notes: req['notes'] as String? ?? '',
    photos: photos,
    contractSigned: contract?['signed_at'] != null,
    contractDate: contract?['delivery_date']?.toString() ?? '',
    warrantyMonths: req['warranty_months'] as int?,
    level: req['level'] as String?,
    placeReady: req['place_ready'] as String?,
    budgetBand: req['budget_band'] as String?,
    needs: strList(req['needs']),
    priorities: strList(req['priorities']),
    fieldGroups: fieldGroups,
    materials: materials,
    stageSteps: [
      for (final d in defs as List)
        (
          names[(d as Map)['key']] as String? ?? '',
          done.contains((d as Map)['key']) ? 'done' : 'pending',
        ),
    ],
  );
});

// ---------------------------------------------------------------------------
// Review providers (E-07/E-08)
// ---------------------------------------------------------------------------
/// Latest review round + its notes + change requests (E-08, E-07 state).
final employeeReviewProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final reviews = await client
      .from('order_reviews')
      .select('id, round, reviewed_at')
      .eq('request_id', orderId)
      .order('round', ascending: false)
      .limit(1).timeout(const Duration(seconds: 20));
  if ((reviews as List).isEmpty) return {'review': null, 'notes': [], 'changes': []};
  final review = reviews.first as Map;
  final rid = review['id'] as String;
  final notes = await client
      .from('order_review_notes')
      .select('position, body_ar')
      .eq('review_id', rid)
      .order('position').timeout(const Duration(seconds: 20));
  final changes = await client
      .from('order_change_requests')
      .select('from_ar, to_ar, saving_egp, state, decided_at')
      .eq('request_id', orderId)
      .order('created_at').timeout(const Duration(seconds: 20));
  return {'review': review, 'notes': notes, 'changes': changes};
});
// ---------------------------------------------------------------------------
// E-05 معاينة الطلب
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Quote providers (E-09..E-12)
// ---------------------------------------------------------------------------
/// Draft (or latest) quote version + items for the editor (E-09..E-11).
class QuoteDraft {
  const QuoteDraft({
    required this.versionId,
    required this.status,
    required this.validUntil,
    required this.items,
    required this.warrantyMonths,
    required this.depositPercent,
  });
  final String? versionId;
  final String status;
  final String validUntil;
  final List<Map<String, dynamic>> items;
  final int? warrantyMonths;
  final int depositPercent;
}

final employeeQuoteProvider =
    FutureProvider.family<QuoteDraft, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('id, warranty_months')
      .eq('id', orderId)
      .single().timeout(const Duration(seconds: 20));

  // A request can carry several quotes — one per room. Never assume a
  // single row: read them all and prefer the accepted version.
  final quotes = await client
      .from('quotes')
      .select('id, current_version_id, created_at')
      .eq('request_id', orderId)
      .order('created_at')
      .timeout(const Duration(seconds: 20));
  final versionIds = <String>[
    for (final q in quotes)
      if (q['current_version_id'] != null) q['current_version_id'] as String,
  ];
  String? versionId;
  String status = 'none';
  String validUntil = '';
  String? vid = versionIds.isEmpty ? null : versionIds.last;
  if (versionIds.isNotEmpty) {
    final statuses = await client
        .from('quote_versions')
        .select('id, status')
        .inFilter('id', versionIds)
        .timeout(const Duration(seconds: 20));
    for (final s in statuses) {
      if (s['status'] == 'accepted') vid = s['id'] as String;
    }
  }
  if (vid != null) {
    final v = await client
        .from('quote_versions')
        .select('id, status, valid_until')
        .eq('id', vid)
        .maybeSingle().timeout(const Duration(seconds: 20));
    if (v != null) {
      versionId = v['id'] as String;
      status = v['status'] as String;
      validUntil = v['valid_until']?.toString() ?? '';
    }
  }
  List<Map<String, dynamic>> items = const [];
  if (versionId != null) {
    final rows = await client
        .from('quote_items')
        .select('id, kind, title, qty, unit, unit_price, line_total, '
            'availability_status, feasibility_status')
        .eq('version_id', versionId)
        .order('sort').timeout(const Duration(seconds: 20));
    items = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  }
  final cfg = await client
      .from('app_config')
      .select('value')
      .eq('key', 'payment_deposit_percent')
      .maybeSingle().timeout(const Duration(seconds: 20));
  var deposit = 40;
  try {
    deposit = int.tryParse(
            jsonDecode(cfg?['value']?.toString() ?? '40').toString()) ??
        40;
  } catch (_) {}
  return QuoteDraft(
    versionId: versionId,
    status: status,
    validUntil: validUntil,
    items: items,
    warrantyMonths: req['warranty_months'] as int?,
    depositPercent: deposit,
  );
});

/// Materials picker data (material_colors — public read).
final employeeMaterialsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('material_colors')
      .select('id, code, name_ar, manufacturer_id, board_price, price_unit, approval_status')
      .eq('approval_status', 'approved')
      .order('code').timeout(const Duration(seconds: 20));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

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
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final results = await Future.wait<dynamic>([
    client.from('order_contracts').select().eq('request_id', orderId).maybeSingle(),
    client.from('order_payments').select().eq('request_id', orderId),
    client.from('payment_proofs').select().order('created_at', ascending: false),
    client.from('deliveries').select().eq('request_id', orderId).maybeSingle(),
    client.from('app_config').select('value').eq('key', 'payment_deposit_percent').maybeSingle(),
  ]);
  var deposit = 40;
  try {
    final v = results[4];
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
    delivery: results[3] as Map<String, dynamic>?,
    depositPercent: deposit,
  );
});

// ---------------------------------------------------------------------------
// Conversation / complaints / notifications providers
// ---------------------------------------------------------------------------
/// Conversation for a request (type='request'), created lazily.
final requestConversationProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  var conv = await client
      .from('conversations')
      .select('id, status, rating, rated_at')
      .eq('request_id', orderId)
      .eq('type', 'request')
      .maybeSingle().timeout(const Duration(seconds: 20));
  if (conv == null) {
    // الـRPC بيرجع uuid (نص)، مش صف — تحويله لـMap كان بيوقع الشات.
    final created = await client.rpc('ensure_request_conversation',
        params: {'p_request_id': orderId}).timeout(const Duration(seconds: 20));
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
      .order('created_at').timeout(const Duration(seconds: 20));
  return {'id': id, 'status': conv['status'], 'messages': msgs};
});

/// E-24: محادثة واحدة لكل طلب (مش لكل شخص).
///
/// كل صف طلب: رقمه واسمه، العميل، الخبير المسؤول، آخر رسالة، وعدد رسايل
/// العميل اللي لسه مقروءتش. الرسايل الداخلية مش محسوبة ولا بتظهر.
final employeeConversationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final reqs = await client
      .from('requests')
      .select('id, order_number, status, customer_id, assigned_expert_id, '
          'created_at, categories(name_ar)')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .timeout(const Duration(seconds: 20));
  final rows = [for (final r in reqs as List) Map<String, dynamic>.from(r as Map)];
  if (rows.isEmpty) return const [];
  final ids = [for (final r in rows) r['id'] as String];

  final convs = await client
      .from('conversations')
      .select('id, request_id, status, updated_at')
      .inFilter('request_id', ids)
      .eq('type', 'request')
      .order('updated_at', ascending: false)
      .timeout(const Duration(seconds: 20));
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
        .timeout(const Duration(seconds: 20));
    for (final p in profiles as List) {
      final m = p as Map;
      final name = (m['full_name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) names[m['id'] as String] = name;
    }
  }

  final out = <Map<String, dynamic>>[];
  for (final r in rows) {
    final conv = convByRequest[r['id']];
    if (conv == null) continue; // طلب لسه مفتحش محادثة
    final conversationId = conv['id'] as String;
    final customerId = r['customer_id'] as String?;

    final last = await client
        .from('messages')
        .select('body, created_at, kind, internal')
        .eq('conversation_id', conversationId)
        .eq('internal', false)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));

    var unread = 0;
    if (customerId != null) {
      final res = await client
          .from('messages')
          .select('id')
          .eq('conversation_id', conversationId)
          .eq('sender_id', customerId)
          .isFilter('read_at', null)
          .count(CountOption.exact)
          .timeout(const Duration(seconds: 20));
      unread = res.count;
    }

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
      'unread': unread,
    });
  }
  return out;
});

/// E-22: complaints on my orders.
final employeeComplaintsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('complaints')
      .select('id, kind, order_number, description, status, created_at, staff_note')
      .order('created_at', ascending: false)
      .limit(50).timeout(const Duration(seconds: 20));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

/// E-26: my notifications.
final employeeNotificationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return const [];
  final rows = await client
      .from('notifications')
      .select('id, type, payload, read_at, created_at')
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .limit(50).timeout(const Duration(seconds: 20));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

/// E-25: صندوق مهام الموظف — كل المهام المفتوحة من staff_list_tasks.
final employeeTasksProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final rows = await Supabase.instance.client
      .rpc('staff_list_tasks', params: {'p_status': 'open'})
      .timeout(const Duration(seconds: 20));
  return [
    for (final r in rows as List) Map<String, dynamic>.from(r as Map),
  ];
});

/// يرجّع الطلب للعميل بسبب مكتوب. الطلب مايتلغيش: حالته بتبقى rejected،
/// والعميل بيشوف السبب ويعدّل ويبعت تاني.
Future<void> rejectEmployeeRequest(String requestId, String reason) async {
  await Supabase.instance.client.rpc<dynamic>('reject_request', params: {
    'p_request_id': requestId,
    'p_reason': reason,
  }).timeout(const Duration(seconds: 20));
}

// ---------------------------------------------------------------------------
// طلبات التحقق (verification_requests)
// ---------------------------------------------------------------------------

/// طلب تحقق على عرض سعر: مين طلبه، وأنهي طلب، وحالته.
class VerificationItem {
  const VerificationItem({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.orderNumber,
    required this.requestId,
    required this.requestedBy,
    required this.versionNo,
    required this.total,
  });

  final String id;
  final String status;
  final DateTime? createdAt;
  final String orderNumber;
  final String requestId;
  final String requestedBy;
  final int versionNo;
  final double total;
}

String? _nested(Map row, List<String> path) {
  Object? cur = row;
  for (final key in path) {
    if (cur is! Map) return null;
    cur = cur[key];
  }
  return cur?.toString();
}

final verificationsProvider =
    FutureProvider<List<VerificationItem>>((ref) async {
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('verification_requests')
      .select('''
        id, status, created_at,
        quote_versions(version_no, total, quotes(request_id,
          requests(order_number))),
        profiles!requested_by(full_name)
      ''')
      .inFilter('status', ['pending', 'in_progress'])
      .order('created_at')
      .timeout(const Duration(seconds: 20));

  return [
    for (final r in rows as List)
      VerificationItem(
        id: (r as Map)['id'] as String,
        status: r['status'] as String? ?? '',
        createdAt: DateTime.tryParse('${r['created_at']}'),
        orderNumber: _nested(r, ['quote_versions', 'quotes', 'requests',
                'order_number']) ??
            '—',
        requestId: _nested(r, ['quote_versions', 'quotes', 'request_id']) ?? '',
        requestedBy: _nested(r, ['profiles', 'full_name']) ?? '—',
        versionNo: int.tryParse(
                _nested(r, ['quote_versions', 'version_no']) ?? '') ??
            0,
        total: double.tryParse(
                _nested(r, ['quote_versions', 'total']) ?? '') ??
            0,
      ),
  ];
});

Future<void> resolveVerification(String id, String note) async {
  await Supabase.instance.client.rpc<dynamic>(
    'staff_resolve_verification',
    params: {'p_verification_id': id, 'p_note': note},
  ).timeout(const Duration(seconds: 20));
}

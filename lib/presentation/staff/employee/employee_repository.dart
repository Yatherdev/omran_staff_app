import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../staff_journey_v2.dart';
import '../staff_labels.dart';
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

// ---------------------------------------------------------------------------
// Order units (نظام الوحدات) — moved out of employee_order_detail_screen.
// ---------------------------------------------------------------------------

class OrderUnitData {
  const OrderUnitData({
    required this.id,
    required this.name,
    required this.notes,
    required this.sizeText,
    required this.materialText,
    required this.colorText,
    required this.photoPaths,
    required this.unlinkedPhotoCount,
    required this.price,
  });

  final String id;
  final String name;
  final String notes;
  final String sizeText;
  final String materialText;
  final String colorText;
  final List<String> photoPaths;

  /// صور من غير room_id اتحطت على أول وحدة (§5.5) — بنقول عددها بس.
  final int unlinkedPhotoCount;

  /// مجموع بنود عرض السعر اللي عليها room_id بتاع الوحدة دي.
  final double? price;

  int get photoCount => photoPaths.length;
}

/// كل اللي الشاشة بتحتاجه عن طلب واحد، في قراءة واحدة.
class OrderUnitsData {
  const OrderUnitsData({
    required this.orderNumber,
    required this.status,
    required this.customerName,
    required this.phone,
    required this.area,
    required this.submittedAtIso,
    required this.categoryName,
    required this.areaText,
    required this.budgetBand,
    required this.notes,
    required this.signedAtIso,
    required this.units,
    required this.photoTotal,
    required this.quoteTotal,
    required this.paid,
  });

  final String orderNumber;
  final String status;
  final String customerName;
  final String phone;
  final String area;
  final String? submittedAtIso;
  final String categoryName;
  final String areaText;
  final String? budgetBand;
  final String notes;
  final String? signedAtIso;
  final List<OrderUnitData> units;
  final int photoTotal;
  final double? quoteTotal;
  final double paid;
}

String _nestedString(Map row, List<String> path) {
  Object? current = row;
  for (final key in path) {
    if (current is! Map) return '';
    current = current[key];
  }
  return current is String ? current : '';
}

String _distinctJoin(Iterable<String> values) {
  final out = <String>[];
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isNotEmpty && !out.contains(trimmed)) out.add(trimmed);
  }
  return out.join(' · ');
}

/// نفس قراءة employeeOrderDetailProvider لكن بنظام الوحدات: كل وحدة لوحدها.
/// المكان الطبيعي للـprovider ده في employee_repository.dart — موجود هنا
/// لأن التسليم ملف واحد، وبيقرأ نفس الجداول بنفس الأسماء.
///
/// الأعمدة الجديدة اللي بتيجي مع migration 20261216000001 (ملف A):
/// request_rooms.notes_ar · request_photos.room_id ·
/// request_material_choices.room_id · quote_items.room_id.
final employeeOrderUnitsProvider =
    FutureProvider.family<OrderUnitsData, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final rows = await Future.wait<dynamic>([
    client
        .from('requests')
        .select('id, order_number, status, category_id, area_text, notes, '
            'budget_band, submitted_at, created_at, '
            'profiles!requests_customer_id_fkey(full_name, phone, area)')
        .eq('id', orderId)
        .single()
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_rooms')
        .select('id, sort, category_id, notes_ar, categories(name_ar)')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_photos')
        .select('id, storage_path, sort, created_at, room_id')
        .eq('request_id', orderId)
        .order('sort')
        .order('created_at')
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_field_values')
        .select('field_key, label_ar, value_cm, source, sort')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 20)),
    client
        .from('request_material_choices')
        .select('room_id, material_colors(code, name_ar, manufacturers(name))')
        .eq('request_id', orderId)
        .timeout(const Duration(seconds: 20)),
    client
        .from('order_payments')
        .select('amount_egp, state')
        .eq('request_id', orderId)
        .timeout(const Duration(seconds: 20)),
    client
        .from('order_contracts')
        .select('signed_at')
        .eq('request_id', orderId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20)),
  ]);

  final request = rows[0] as Map<String, dynamic>;
  final profile = request['profiles'] as Map<String, dynamic>?;
  final roomRows = [
    for (final r in rows[1] as List) Map<String, dynamic>.from(r as Map),
  ];
  final photoRows = [
    for (final r in rows[2] as List) Map<String, dynamic>.from(r as Map),
  ];
  final fieldRows = [
    for (final r in rows[3] as List) Map<String, dynamic>.from(r as Map),
  ];
  final choiceRows = [
    for (final r in rows[4] as List) Map<String, dynamic>.from(r as Map),
  ];

  var paid = 0.0;
  for (final row in rows[5] as List) {
    final payment = row as Map;
    if (payment['state'] == 'paid') {
      paid += (payment['amount_egp'] as num?)?.toDouble() ?? 0;
    }
  }
  final contract = rows[6] as Map<String, dynamic>?;

  // عرض السعر الحالي: الإجمالي + بنود كل وحدة.
  final quote = await client
      .from('quotes')
      .select('current_version_id')
      .eq('request_id', orderId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));
  double? quoteTotal;
  final priceByRoom = <String, double>{};
  final versionId = quote?['current_version_id'] as String?;
  if (versionId != null) {
    final version = await client
        .from('quote_versions')
        .select('total')
        .eq('id', versionId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
    quoteTotal = (version?['total'] as num?)?.toDouble();
    final items = await client
        .from('quote_items')
        .select('room_id, line_total')
        .eq('version_id', versionId)
        .timeout(const Duration(seconds: 20));
    for (final item in items as List) {
      final line = item as Map;
      final roomId = line['room_id'] as String?;
      final amount = (line['line_total'] as num?)?.toDouble();
      if (roomId == null || amount == null) continue;
      priceByRoom[roomId] = (priceByRoom[roomId] ?? 0) + amount;
    }
  }

  List<Map<String, dynamic>> valuesOfUnit(String categoryId, bool whole) {
    if (whole) return fieldRows;
    final prefix = '$categoryId:';
    return [
      for (final value in fieldRows)
        if ('${value['field_key']}'.startsWith(prefix)) value,
    ];
  }

  String sizeTextOf(List<Map<String, dynamic>> values) {
    final parts = <String>[];
    for (final value in values) {
      final cm = (value['value_cm'] as num?)?.toDouble();
      if (cm != null) parts.add(formatNumberAr(cm));
    }
    return parts.join(' × ');
  }

  List<Map<String, dynamic>> choicesOfUnit(String roomId, bool whole) {
    if (whole) return choiceRows;
    return [
      for (final choice in choiceRows)
        if (choice['room_id'] == roomId) choice,
    ];
  }

  OrderUnitData buildUnit({
    required String id,
    required String name,
    required String notes,
    required String categoryId,
    required bool whole,
    required bool isFirst,
  }) {
    final ownPhotos = whole
        ? photoRows
        : [
            for (final photo in photoRows)
              if (photo['room_id'] == id) photo,
          ];
    final unlinked = (isFirst && !whole)
        ? [
            for (final photo in photoRows)
              if (photo['room_id'] == null) photo,
          ]
        : const <Map<String, dynamic>>[];
    final paths = <String>[];
    for (final photo in [...ownPhotos, ...unlinked]) {
      final path = photo['storage_path'] as String? ?? '';
      if (path.isNotEmpty) paths.add(path);
    }
    final choices = choicesOfUnit(id, whole);
    return OrderUnitData(
      id: id,
      name: name,
      notes: notes,
      sizeText: sizeTextOf(valuesOfUnit(categoryId, whole)),
      materialText: _distinctJoin([
        for (final choice in choices)
          _nestedString(choice, ['material_colors', 'manufacturers', 'name']),
      ]),
      colorText: _distinctJoin([
        for (final choice in choices)
          _nestedString(choice, ['material_colors', 'name_ar']),
      ]),
      photoPaths: paths,
      unlinkedPhotoCount: unlinked.length,
      price: whole ? quoteTotal : priceByRoom[id],
    );
  }

  // نوع الطلب العام: categories.name_ar بتاع requests.category_id.
  final requestCategoryId = request['category_id'] as String?;
  var requestCategoryName = '';
  if (requestCategoryId != null) {
    final category = await client
        .from('categories')
        .select('name_ar')
        .eq('id', requestCategoryId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
    requestCategoryName = category?['name_ar'] as String? ?? '';
  }

  final units = <OrderUnitData>[];
  if (roomRows.isEmpty) {
    // طلب من غير وحدات: الوحدة الواحدة هي نوع الطلب نفسه (§5.3).
    if (requestCategoryName.isNotEmpty) {
      units.add(buildUnit(
        id: '',
        name: requestCategoryName,
        notes: '',
        categoryId: requestCategoryId ?? '',
        whole: true,
        isFirst: true,
      ));
    }
  } else {
    for (var i = 0; i < roomRows.length; i++) {
      final room = roomRows[i];
      units.add(buildUnit(
        id: '${room['id']}',
        name: _nestedString(room, ['categories', 'name_ar']),
        notes: '${room['notes_ar'] ?? ''}',
        categoryId: '${room['category_id'] ?? ''}',
        whole: false,
        isFirst: i == 0,
      ));
    }
  }

  return OrderUnitsData(
    orderNumber: '${request['order_number'] ?? ''}',
    status: '${request['status'] ?? ''}',
    customerName: '${profile?['full_name'] ?? ''}',
    phone: '${profile?['phone'] ?? ''}',
    area: '${profile?['area'] ?? ''}',
    submittedAtIso: request['submitted_at']?.toString() ??
        request['created_at']?.toString(),
    categoryName: requestCategoryName,
    areaText: '${request['area_text'] ?? ''}',
    budgetBand: request['budget_band'] as String?,
    notes: '${request['notes'] ?? ''}',
    signedAtIso: contract?['signed_at']?.toString(),
    units: units,
    photoTotal: photoRows.length,
    quoteTotal: quoteTotal,
    paid: paid,
  );
});

// ---------------------------------------------------------------------------
// Orders board — moved out of employee_orders_screen.
// ---------------------------------------------------------------------------

String _text(dynamic value) => value == null ? '' : '$value';
/// صف واحد في قائمة الطلبات — كل حاجة الكارت بيرسمها، من نفس الـquery.
/// المصادر زي قسم ٣ في البرومبت: requests · profiles · categories · quotes ·
/// quote_versions · order_payments · order_contracts · request_status_history ·
/// tasks · bookings · order_stages.
class EmployeeOrderRow {
  const EmployeeOrderRow({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.categoryName,
    required this.areaText,
    required this.status,
    required this.budgetBand,
    required this.total,
    required this.paid,
    required this.isLate,
    required this.daysLate,
    required this.untouched,
    required this.submittedAt,
    required this.lastMoveStatus,
    required this.lastMoveAt,
    required this.openTaskTitle,
    required this.bookingKind,
    required this.bookingAt,
    required this.deliveryDate,
    required this.handoverOn,
  });

  final String id;
  final String orderNumber;
  final String customerName;
  final String categoryName;
  final String areaText;
  final String status;
  final String? budgetBand;

  /// quote_versions.total — null معناها لسه من غير سعر (مش صفر).
  final num? total;

  /// مجموع order_payments اللي state = paid.
  final num paid;

  final bool isLate;
  final int daysLate;
  final bool untouched;
  final DateTime? submittedAt;

  /// request_status_history: آخر حركة (to_status + created_at).
  final String? lastMoveStatus;
  final DateTime? lastMoveAt;

  /// tasks.title لو فيه تاسك مفتوح على الطلب.
  final String? openTaskTitle;

  /// bookings: أقرب حجز مستني تأكيد.
  final String? bookingKind;
  final DateTime? bookingAt;

  /// order_contracts.delivery_date.
  final DateTime? deliveryDate;

  /// order_stages: تاريخ التسليم الفعلي (stage_key = handover).
  final DateTime? handoverOn;

  /// الباقي بيتحسب في Dart من الرقمين اللي على الشاشة (قاعدة الفلوس ٢).
  num? get remaining => total == null ? null : total! - paid;

  bool get isDone =>
      status == 'delivered' ||
      status == 'closed' ||
      status == 'cancelled' ||
      status == 'rejected';

  /// المرحلة المالية (قسم ٤): budget / quote / agreed.
  String get moneyPhase {
    switch (status) {
      case 'submitted':
      case 'in_review':
      case 'awaiting_customer':
        return 'budget';
      case 'quoted':
      case 'negotiating':
      case 'verification_requested':
        return 'quote';
      case 'cancelled':
      case 'rejected':
        return paid > 0 ? 'agreed' : 'budget';
      default:
        return 'agreed';
    }
  }

  /// «المطلوب منك» (قسم ٩.٥): التاسك المفتوح الأول، وبعده خريطة الحالة.
  String? get actionText {
    final task = openTaskTitle?.trim() ?? '';
    if (task.isNotEmpty) return task;
    switch (status) {
      case 'submitted':
        if (orderNumber.trim().isEmpty || areaText.trim().isEmpty) {
          return 'كمّل بيانات الطلب';
        }
        return 'ارفع الطلب وابعت عرض السعر';
      case 'in_review':
        return 'راجع الطلب وحدّد الخطوة الجاية';
      case 'awaiting_customer':
        return 'مستني رد العميل — تابع لو عدّى يومين';
      case 'quoted':
        return 'كمّل عرض السعر وابعته للعميل';
      case 'negotiating':
        return 'راجع تفاوض العميل';
      case 'verification_requested':
        return 'ردّ على طلب التوثيق';
      case 'ready_for_delivery':
        return 'حدّد موعد التسليم';
      default:
        return null;
    }
  }

  /// السطر الهادي لما مفيش تصرّف مطلوب من الموظف (قسم ٩.٦).
  String? get quietLine {
    if (actionText != null) return null;
    switch (status) {
      case 'awaiting_contract':
      case 'contracted':
        if (bookingKind != null && bookingAt != null) {
          return 'مستني ${bookingKindAr(bookingKind)} · '
              '${formatDateAr(bookingAt!.toIso8601String())}';
        }
        return 'مستني خطوة العميل';
      case 'in_production':
        if (deliveryDate != null) {
          return 'الورشة شغّالة · التسليم المتوقع '
              '${formatDateAr(deliveryDate!.toIso8601String())}';
        }
        return 'الورشة شغّالة · مفيش ميعاد تسليم مسجّل';
      case 'delivered':
        if (handoverOn != null) {
          return 'اتسلم · الضمان يبدأ '
              '${formatDateAr(handoverOn!.toIso8601String())}';
        }
        if (deliveryDate != null) {
          return 'اتسلم · الضمان يبدأ '
              '${formatDateAr(deliveryDate!.toIso8601String())}';
        }
        return 'اتسلم';
      case 'closed':
        final left = remaining ?? 0;
        if (left > 0) return 'الطلب مقفول · فيه باقي ${formatEgpAr(left)}';
        return 'الطلب مقفول · مفيش مستحقات';
      case 'cancelled':
      case 'rejected':
        return 'الطلب مقفول · مفيش مستحقات';
      default:
        return null;
    }
  }
}

/// كل الطلبات (غير المسودة) في رحلة واحدة، وكل الأرقام اللي الكارت محتاجها.
/// بيسمع authStateProvider و staffDbTickProvider زي باقي بروفايدرات الموظف،
/// فالتحديث من التطبيق التاني أو من زميل بيوصل من غير refresh يدوي.
final employeeOrdersBoardProvider =
    FutureProvider<List<EmployeeOrderRow>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);

  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return const [];

  final requestRows = await client
      .from('requests')
      .select('id, order_number, status, category_id, customer_id, budget_band, '
          'area_text, submitted_at, created_at, staff_first_action_at')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .limit(300)
      .timeout(const Duration(seconds: 20)) as List;

  if (requestRows.isEmpty) return const [];
  final ids = [for (final r in requestRows) (r as Map)['id'] as String];

  final customerIds = <String>[];
  for (final r in requestRows) {
    final customerId = (r as Map)['customer_id'];
    if (customerId is String && customerId.isNotEmpty) customerIds.add(customerId);
  }

  final results = await Future.wait([
    customerIds.isEmpty
        ? Future.value(const <Map<String, dynamic>>[])
        : client
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', customerIds),
    client.from('categories').select('id, name_ar'),
    client.from('quotes').select('id, request_id, current_version_id'),
    client.from('quote_versions').select('id, quote_id, total'),
    client
        .from('order_payments')
        .select('request_id, amount_egp, state')
        .inFilter('request_id', ids),
    client
        .from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
    client
        .from('request_status_history')
        .select('request_id, to_status, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client
        .from('tasks')
        .select('request_id, title, status, due_at, created_at')
        .inFilter('request_id', ids)
        .inFilter('status', ['open', 'in_progress'])
        .order('created_at', ascending: false),
    client
        .from('bookings')
        .select('request_id, kind, status, scheduled_at')
        .inFilter('request_id', ids)
        .inFilter('status', ['requested', 'confirmed'])
        .order('scheduled_at', ascending: true),
    client
        .from('order_stages')
        .select('request_id, stage_key, happened_on, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
  ]);

  final profiles = {for (final p in results[0] as List) (p as Map)['id']: p};
  final categories = {for (final c in results[1] as List) (c as Map)['id']: c};
  final versions = {for (final v in results[3] as List) (v as Map)['id']: v};

  // الإجمالي = quote_versions.total بتاع quotes.current_version_id.
  final totalByRequest = <String, num>{};
  for (final q in results[2] as List) {
    final row = q as Map;
    final version = versions[row['current_version_id']];
    final total = version is Map ? version['total'] as num? : null;
    if (total != null && total > 0) {
      totalByRequest[_text(row['request_id'])] = total;
    }
  }

  // المدفوع = مجموع order_payments.amount_egp اللي state = paid.
  final paidByRequest = <String, num>{};
  for (final p in results[4] as List) {
    final row = p as Map;
    if (row['state'] != 'paid') continue;
    final id = _text(row['request_id']);
    final amount = (row['amount_egp'] as num?) ?? 0;
    paidByRequest[id] = (paidByRequest[id] ?? 0) + amount;
  }

  final deliveryByRequest = <String, DateTime>{};
  for (final c in results[5] as List) {
    final row = c as Map;
    final date = DateTime.tryParse(_text(row['delivery_date']));
    if (date != null) deliveryByRequest[_text(row['request_id'])] = date;
  }

  final lastMoveByRequest = <String, Map>{};
  for (final h in results[6] as List) {
    final row = h as Map;
    lastMoveByRequest.putIfAbsent(_text(row['request_id']), () => row);
  }

  final taskByRequest = <String, String>{};
  for (final t in results[7] as List) {
    final row = t as Map;
    final title = row['title'];
    if (title is String && title.trim().isNotEmpty) {
      taskByRequest.putIfAbsent(_text(row['request_id']), () => title);
    }
  }

  final bookingByRequest = <String, Map>{};
  for (final b in results[8] as List) {
    final row = b as Map;
    bookingByRequest.putIfAbsent(_text(row['request_id']), () => row);
  }

  final handoverByRequest = <String, DateTime>{};
  for (final s in results[9] as List) {
    final row = s as Map;
    if (row['stage_key'] != 'handover') continue;
    final on = DateTime.tryParse(_text(row['happened_on']));
    if (on != null) handoverByRequest.putIfAbsent(_text(row['request_id']), () => on);
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final out = <EmployeeOrderRow>[];

  for (final r in requestRows) {
    final m = r as Map;
    final id = _text(m['id']);
    final status = _text(m['status']);
    final customerId = m['customer_id'];
    final profile = customerId is String ? profiles[customerId] : null;
    final categoryId = m['category_id'];
    final category = categoryId == null ? null : categories[categoryId];
    final delivery = deliveryByRequest[id];
    final terminal = status == 'delivered' ||
        status == 'closed' ||
        status == 'cancelled' ||
        status == 'rejected';
    // متأخر = ميعاد تسليم فات والطلب لسه شغّال.
    var daysLate = 0;
    if (delivery != null && delivery.isBefore(today) && !terminal) {
      daysLate = today.difference(delivery).inDays;
    }
    final late = daysLate > 0;
    final lastMove = lastMoveByRequest[id];
    final booking = bookingByRequest[id];

    out.add(EmployeeOrderRow(
      id: id,
      orderNumber: _text(m['order_number']),
      customerName: profile is Map ? _text(profile['full_name']) : '',
      categoryName: category is Map ? _text(category['name_ar']) : '',
      areaText: _text(m['area_text']),
      status: status,
      budgetBand: m['budget_band'] as String?,
      total: totalByRequest[id],
      paid: paidByRequest[id] ?? 0,
      isLate: late,
      daysLate: daysLate,
      untouched: m['staff_first_action_at'] == null,
      submittedAt: DateTime.tryParse(_text(m['submitted_at'] ?? m['created_at'])),
      lastMoveStatus: lastMove == null ? null : _text(lastMove['to_status']),
      lastMoveAt: lastMove == null
          ? null
          : DateTime.tryParse(_text(lastMove['created_at'])),
      openTaskTitle: taskByRequest[id],
      bookingKind: booking == null ? null : _text(booking['kind']),
      bookingAt: booking == null
          ? null
          : DateTime.tryParse(_text(booking['scheduled_at'])),
      deliveryDate: delivery,
      handoverOn: handoverByRequest[id],
    ));
  }

  return out;
});

// ---------------------------------------------------------------------------
// Unit page data — moved out of employee_unit_screen.
// ---------------------------------------------------------------------------

typedef UnitRef = ({String orderId, String unitId});

/// وحدة واحدة وكل اللي صفحة الوحدة بتعرضه (§11.1).
class EmployeeUnit {
  const EmployeeUnit({
    required this.id,
    required this.name,
    required this.orderNumber,
    required this.customerName,
    required this.status,
    required this.sizeText,
    required this.materialText,
    required this.colorText,
    required this.customerNote,
    required this.staffNote,
    required this.unitTotal,
    required this.photoPaths,
  });

  /// request_rooms.id
  final String id;

  /// categories.name_ar
  final String name;

  /// requests.order_number
  final String orderNumber;

  /// profiles.full_name
  final String customerName;

  /// requests.status
  final String status;

  /// request_field_values → «٢٤٠ × ٢٠٠»
  final String sizeText;

  /// request_material_choices → «المصنع · الكود»
  final String materialText;

  /// material_colors.name_ar
  final String colorText;

  /// request_rooms.notes_ar
  final String customerNote;

  /// request_rooms.staff_note_ar
  final String staffNote;

  /// SUM(quote_items.line_total) للوحدة، وبس لما العرض يكون متفق عليه (§5.6).
  final double? unitTotal;

  /// request_photos.storage_path بترتيب sort ثم created_at.
  final List<String> photoPaths;
}

/// الوحدة اتمسحت وهي مفتوحة (§11.5) — الشاشة بترجع لشاشة الطلب.
class UnitGoneException implements Exception {
  const UnitGoneException();
}

/// بيانات صفحة الوحدة كاملة.
// TODO(move): §11.1 عايز الprovider ده في employee/employee_repository.dart.
final employeeUnitProvider =
    FutureProvider.family<EmployeeUnit, UnitRef>((ref, unitRef) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  // ١) وحدات الطلب — منها اسم الوحدة وملاحظاتها.
  final roomRows = await client
      .from('request_rooms')
      .select('id, sort, category_id, notes_ar, staff_note_ar, '
          'categories(name_ar)')
      .eq('request_id', unitRef.orderId)
      .order('sort')
      .timeout(wait);

  Map<String, dynamic>? room;
  var firstRoomId = '';
  for (final row in roomRows as List) {
    final r = Map<String, dynamic>.from(row as Map);
    if (firstRoomId.isEmpty) firstRoomId = r['id'] as String;
    if (r['id'] == unitRef.unitId) room = r;
  }

  // طلب قديم من غير وحدات = الوحدة هي الطلب نفسه (§5.3).
  final hasRooms = firstRoomId.isNotEmpty;
  if (hasRooms && room == null) throw const UnitGoneException();
  final unitId = room?['id'] as String? ?? '';
  final isFirstUnit = !hasRooms || unitId == firstRoomId;

  // ٢) الطلب والعميل.
  final req = await client
      .from('requests')
      .select('order_number, status, category_id, width_cm, depth_cm, '
          'height_cm, notes, profiles!requests_customer_id_fkey(full_name)')
      .eq('id', unitRef.orderId)
      .single()
      .timeout(wait);
  final profile = req['profiles'] as Map?;

  // ٣) نوع الوحدة: من الوحدة، أو من تصنيف الطلب لو الطلب من غير وحدات.
  var unitName = (room?['categories'] as Map?)?['name_ar'] as String? ?? '';
  if (unitName.isEmpty) {
    final categoryId = req['category_id'] as String?;
    if (categoryId != null) {
      final category = await client
          .from('categories')
          .select('name_ar')
          .eq('id', categoryId)
          .maybeSingle()
          .timeout(wait);
      unitName = category?['name_ar'] as String? ?? '';
    }
  }

  // ٤) المقاس: حقول الوحدة، والتجميع من buildRequestFieldGroups (§3.1).
  final fieldRows = await client
      .from('request_field_values')
      .select('field_key, label_ar, value_cm, source, sort')
      .eq('request_id', unitRef.orderId)
      .order('sort')
      .timeout(wait);

  final sizeParts = <String>[];
  if (hasRooms) {
    final prefix = '${room!['category_id']}:';
    final unitValues = [
      for (final row in fieldRows as List)
        if ('${(row as Map)['field_key'] ?? ''}'.startsWith(prefix)) row,
    ];
    for (final group in buildRequestFieldGroups(unitValues, [room!])) {
      for (final fieldRow in group.rows) {
        if (fieldRow.valueCm != null) {
          sizeParts.add(formatNumberAr(fieldRow.valueCm));
        }
      }
    }
  } else {
    for (final cm in [req['width_cm'], req['depth_cm'], req['height_cm']]) {
      if (cm is num) sizeParts.add(formatNumberAr(cm));
    }
  }

  // ٥) الخامة واللون: اختيارات الوحدة بس (§5.4) — الوحدة ممكن يكون لها أكتر من اختيار.
  final materialRows = await client
      .from('request_material_choices')
      .select('id, note, sample_requested, room_id, '
          'material_colors(code, name_ar, manufacturers(name))')
      .eq('request_id', unitRef.orderId)
      .timeout(wait);

  final materials = <String>[];
  final colors = <String>[];
  for (final row in materialRows as List) {
    final r = row as Map;
    if (hasRooms && r['room_id'] != unitId) continue;
    final color = r['material_colors'] as Map?;
    final code = color?['code'] as String? ?? '';
    final colorName = color?['name_ar'] as String? ?? '';
    final maker = (color?['manufacturers'] as Map?)?['name'] as String? ?? '';
    final material = [maker, code].where((s) => s.isNotEmpty).join(' · ');
    if (material.isNotEmpty) materials.add(material);
    if (colorName.isNotEmpty) colors.add(colorName);
  }

  // ٦) الصور: صور الوحدة، والصور اللي من غير وحدة بتنزل على أول وحدة (§5.5).
  final photoRows = await client
      .from('request_photos')
      .select('id, storage_path, sort, created_at, room_id')
      .eq('request_id', unitRef.orderId)
      .order('sort')
      .order('created_at')
      .timeout(wait);

  final photoPaths = <String>[];
  for (final row in photoRows as List) {
    final r = row as Map;
    final path = r['storage_path'] as String? ?? '';
    if (path.isEmpty) continue;
    final roomId = r['room_id'] as String?;
    final mine = hasRooms
        ? roomId == unitId || (isFirstUnit && roomId == null)
        : true;
    if (mine) photoPaths.add(path);
  }

  // ٧) سعر الوحدة: مجموع بنود العرض الحالي للوحدة، وبس بعد الاتفاق (§5.6).
  final status = req['status'] as String? ?? '';
  double? unitTotal;
  if (_quoteAgreed(status)) {
    final quote = await client
        .from('quotes')
        .select('current_version_id')
        .eq('request_id', unitRef.orderId)
        .maybeSingle()
        .timeout(wait);
    final versionId = quote?['current_version_id'] as String?;
    if (versionId != null) {
      final itemRows = await client
          .from('quote_items')
          .select('room_id, line_total')
          .eq('version_id', versionId)
          .timeout(wait);
      var sum = 0.0;
      for (final row in itemRows as List) {
        final r = row as Map;
        if (hasRooms && r['room_id'] != unitId) continue;
        sum += (r['line_total'] as num?)?.toDouble() ?? 0;
      }
      // سعر صفر أو مفيش بنود = «—» و«لسه من غير سعر»، مش «٠ ج.م» (§4.1).
      unitTotal = sum > 0 ? sum : null;
    }
  }

  return EmployeeUnit(
    id: unitId,
    name: unitName,
    orderNumber: req['order_number'] as String? ?? '',
    customerName: profile?['full_name'] as String? ?? '',
    status: status,
    sizeText: sizeParts.join(' × '),
    materialText: materials.join(' · '),
    colorText: colors.join(' · '),
    customerNote: hasRooms
        ? (room?['notes_ar'] as String? ?? '')
        : (req['notes'] as String? ?? ''),
    staffNote: room?['staff_note_ar'] as String? ?? '',
    unitTotal: unitTotal,
    photoPaths: photoPaths,
  );
});

/// العرض بيتحسب «متفق عليه» بعد ما الطلب يدخل المراحل دي (§4 و§5.6).
bool _quoteAgreed(String status) => switch (status) {
      'awaiting_contract' ||
      'contracted' ||
      'in_production' ||
      'ready_for_delivery' ||
      'delivered' ||
      'closed' =>
        true,
      _ => false,
    };

// ---------------------------------------------------------------------------
// Photo pins — moved out of employee_photo_notes_screen.
// ---------------------------------------------------------------------------

class UnitPin {
  const UnitPin({
    required this.id,
    required this.x,
    required this.y,
    required this.text,
    required this.authorName,
    required this.createdAt,
    required this.sent,
    this.reply,
  });

  final String id;
  final double x;
  final double y;
  final String text;
  final String authorName;
  final DateTime? createdAt;

  /// الدبوس اللي اتبعت للعميل (فيه sent_at).
  final bool sent;

  /// رد العميل لو موجود — بيتعرض تحت الملاحظة.
  final String? reply;
}

/// صورة من صور الوحدة + دبابيسها بترتيب الإضافة (الأقدم الأول).
class UnitPhoto {
  const UnitPhoto({
    required this.id,
    required this.path,
    required this.kind,
    this.note,
    this.pins = const [],
  });

  final String id;
  final String path;
  final String kind;
  final String? note;
  final List<UnitPin> pins;

  List<UnitPin> get unsentPins => [
        for (final pin in pins)
          if (!pin.sent) pin,
      ];
}

/// اللي الشاشة محتاجاه: اسم الوحدة، حالة الطلب، وصورها بدبابيسها.
class UnitPinsData {
  const UnitPinsData({
    required this.unitName,
    required this.status,
    required this.photos,
  });

  final String unitName;
  final String status;
  final List<UnitPhoto> photos;

  /// كل الدبابيس اللي لسه ما اتبعتتش للعميل في الوحدة كلها (§6.6).
  List<UnitPin> get allUnsentPins => [
        for (final photo in photos) ...photo.unsentPins,
      ];

  List<UnitPhoto> get photosWithUnsentPins => [
        for (final photo in photos)
          if (photo.unsentPins.isNotEmpty) photo,
      ];
}

/// مفتاح البروفايدر: `orderId|roomId` — نفس أسلوب [staffPhotoKey].
String unitPinsKey(String orderId, String roomId) => '$orderId|$roomId';

/// وقت الدبوس بييجي نص: مرة ISO ومعاها Z ومرة من غيرها.
/// بنجرب الشكلين، ولو الاتنين فشلوا بنرجّع null عشان نعرض «—» (§12.7.3).
DateTime? _parsePinTime(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final direct = DateTime.tryParse(raw);
  final parsed = direct ?? DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  return parsed?.toLocal();
}

/// دبابيس الوحدة: قراءة واحدة من `request_photo_annotations` + استعلام واحد
/// لأسماء الكتّاب. الشاشة مبتحاولش تقرا العمود annotations خالص (§6.2).
///
/// TODO(repo §12.1): البروفايدر ده مكانه employee_repository.dart — اتنقل هناك
/// مع باقي بروفايدرات الموظف.
final unitPinsProvider =
    FutureProvider.family<UnitPinsData, String>((ref, unitKey) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);

  final sep = unitKey.indexOf('|');
  final orderId = unitKey.substring(0, sep);
  final roomId = unitKey.substring(sep + 1);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  // (أ) وحدات الطلب — عشان نعرف اسم الوحدة وترتيبها.
  final roomRows = await client
      .from('request_rooms')
      .select('id, category_id, sort')
      .eq('request_id', orderId)
      .order('sort')
      .timeout(wait) as List;

  // (ب) الطلب: حالته (شارة الهيدر) وصنفه (لو الطلب نفسه من غير وحدات).
  final request = await client
      .from('requests')
      .select('status, category_id')
      .eq('id', orderId)
      .maybeSingle()
      .timeout(wait);
  final status = (request?['status'] as String?) ?? '';
  final requestCategoryId = request?['category_id'] as String?;

  // الوحدة المطلوبة. لو الشاشة اتفتحت من غير وحدة بناخد أول وحدة،
  // ولو الطلب نفسه من غير وحدات فالطلب كله وحدة واحدة (§5.3).
  var unitId = roomId;
  if (unitId.isEmpty && roomRows.isNotEmpty) {
    unitId = '${(roomRows.first as Map)['id']}';
  }

  String? categoryId;
  var isFirstUnit = roomRows.isEmpty;
  for (var i = 0; i < roomRows.length; i++) {
    final row = roomRows[i] as Map;
    if ('${row['id']}' == unitId) {
      isFirstUnit = i == 0;
      categoryId = row['category_id'] as String?;
    }
  }
  categoryId ??= requestCategoryId;

  // (ج) اسم الوحدة.
  var unitName = '';
  if (categoryId != null) {
    final category = await client
        .from('categories')
        .select('name_ar')
        .eq('id', categoryId)
        .maybeSingle()
        .timeout(wait);
    unitName = (category?['name_ar'] as String?)?.trim() ?? '';
  }

  // (د) صور الوحدة — من غير عمود annotations (§7.4).
  final photoRows = await client
      .from('request_photos')
      .select('id, storage_path, kind, note, sort, created_at, room_id')
      .eq('request_id', orderId)
      .order('sort')
      .order('created_at')
      .timeout(wait) as List;

  // (هـ) الدبابيس — الطريق الوحيد المسموح للقراءة.
  final pinPayload = await client.rpc(
    'request_photo_annotations',
    params: {'p_request_id': orderId},
  ).timeout(wait);

  final annotationsByPhoto = <String, List<Map<String, dynamic>>>{};
  for (final item in (pinPayload as List? ?? const [])) {
    final row = Map<String, dynamic>.from(item as Map);
    final photoId = '${row['photo_id']}';
    final list = row['annotations'] as List? ?? const [];
    annotationsByPhoto[photoId] = [
      for (final annotation in list) Map<String, dynamic>.from(annotation as Map),
    ];
  }

  // (و) أسماء الكتّاب — استعلام واحد لكل الدبابيس.
  final authorIds = <String>{};
  for (final list in annotationsByPhoto.values) {
    for (final annotation in list) {
      final id = '${annotation['created_by'] ?? ''}';
      if (id.isNotEmpty) authorIds.add(id);
    }
  }
  final authorNames = <String, String>{};
  if (authorIds.isNotEmpty) {
    final profiles = await client
        .from('profiles')
        .select('id, full_name')
        .inFilter('id', authorIds.toList())
        .timeout(wait) as List;
    for (final profile in profiles) {
      final row = profile as Map;
      authorNames['${row['id']}'] = (row['full_name'] as String?)?.trim() ?? '';
    }
  }

  // (ز) التركيب: صور الوحدة، والدبابيس جوّاها بترتيب المصفوفة.
  final photos = <UnitPhoto>[];
  for (final photoRow in photoRows) {
    final row = photoRow as Map;
    final photoRoomId = row['room_id'] as String?;
    // الصور اللي من غير وحدة بتنزل على الوحدة الأولى (§5.5).
    final belongsToUnit =
        photoRoomId == unitId || (photoRoomId == null && isFirstUnit);
    if (!belongsToUnit) continue;

    final photoId = '${row['id']}';
    final annotations = annotationsByPhoto[photoId] ?? const [];
    final pins = <UnitPin>[];
    for (final annotation in annotations) {
      final x = double.tryParse('${annotation['x']}') ?? 0.0;
      final y = double.tryParse('${annotation['y']}') ?? 0.0;
      pins.add(UnitPin(
        id: '${annotation['id']}',
        x: x.clamp(0.0, 1.0).toDouble(),
        y: y.clamp(0.0, 1.0).toDouble(),
        text: (annotation['text'] as String?)?.trim() ?? '',
        authorName: authorNames['${annotation['created_by']}'] ?? '',
        createdAt: _parsePinTime(annotation['created_at'] as String?),
        sent: (annotation['sent_at'] as String?)?.isNotEmpty ?? false,
        reply: (annotation['reply'] as String?)?.trim(),
      ));
    }

    photos.add(UnitPhoto(
      id: photoId,
      path: (row['storage_path'] as String?) ?? '',
      kind: (row['kind'] as String?) ?? '',
      note: row['note'] as String?,
      pins: pins,
    ));
  }

  return UnitPinsData(unitName: unitName, status: status, photos: photos);
});

// ---------------------------------------------------------------------------
// Photo annotations + sending unit notes to the customer chat.
// ---------------------------------------------------------------------------

/// يعلّم دبوس جديد على صورة («add_photo_annotation»).
Future<void> staffAddPhotoAnnotation({
  required String photoId,
  required double x,
  required double y,
  required String text,
}) {
  return Supabase.instance.client
      .rpc('add_photo_annotation', params: {
        'p_photo_id': photoId,
        'p_x': x,
        'p_y': y,
        'p_text': text,
      })
      .timeout(const Duration(seconds: 20));
}

/// يبعت ملاحظات وحدة للعميل: رسالة واحدة بمحتوى كل الدبابيس + تعليم
/// الدبابيس اللي اتبعتت. [clientMsgId] ثابت بين محاولات الإعادة عشان
/// الرسالة متتكررش.
Future<void> staffSendUnitPhotoNotes({
  required String orderId,
  required String unitName,
  required List<String> pinTexts,
  required List<String> photoIds,
  required String clientMsgId,
}) async {
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  final conversationId = await client.rpc(
    'ensure_request_conversation',
    params: {'p_request_id': orderId},
  ).timeout(wait);

  final body = StringBuffer('ملاحظات على صور «${unitName.isEmpty ? '—' : unitName}»:');
  for (var i = 0; i < pinTexts.length; i++) {
    body.write('\n${formatNumberAr(i + 1)}. ${pinTexts[i]}');
  }

  await client.rpc('send_chat_message', params: {
    'p_conversation_id': conversationId,
    'p_body': body.toString(),
    'p_kind': 'text',
    'p_media_path': null,
    'p_client_msg_id': clientMsgId,
    'p_internal': false,
  }).timeout(wait);

  for (final photoId in photoIds) {
    await client.rpc('send_photo_annotations', params: {
      'p_photo_id': photoId,
    }).timeout(wait);
  }
}


// ---------------------------------------------------------------------------
// Employee comm actions (chat / complaints / notifications / tasks).
// ---------------------------------------------------------------------------

/// يقفل محادثة الطلب («close_conversation»).
Future<void> staffCloseConversation(String conversationId) {
  return Supabase.instance.client.rpc('close_conversation', params: {
    'p_conversation_id': conversationId,
    'p_reason': null,
  }).timeout(const Duration(seconds: 20));
}

/// يبعت رسالة في محادثة. [kind]/[mediaPath] للصور والملفات، ونص عادي من غيرهم.
Future<void> staffSendChatMessage({
  required String conversationId,
  String? body,
  required bool internal,
  required String clientMsgId,
  String? kind,
  String? mediaPath,
}) {
  final params = <String, dynamic>{
    'p_conversation_id': conversationId,
    'p_body': body,
    'p_client_msg_id': clientMsgId,
    'p_internal': internal,
  };
  if (kind != null) params['p_kind'] = kind;
  if (mediaPath != null) params['p_media_path'] = mediaPath;
  return Supabase.instance.client
      .rpc('send_chat_message', params: params)
      .timeout(const Duration(seconds: 20));
}

/// يرفع مرفق محادثة على chat-media ويرجّع مساره.
Future<String> staffUploadChatMedia({
  required String conversationId,
  required String clientMsgId,
  required File file,
  required String ext,
}) async {
  final path = '$conversationId/$clientMsgId.$ext';
  await Supabase.instance.client.storage
      .from('chat-media')
      .upload(path, file,
          fileOptions: const FileOptions(upsert: false))
      .timeout(const Duration(seconds: 40));
  return path;
}

/// يعلّم محادثة مقروءة للموظف («mark_conversation_read»).
Future<void> staffMarkConversationRead(String conversationId) {
  return Supabase.instance.client
      .rpc('mark_conversation_read',
          params: {'p_conversation_id': conversationId})
      .timeout(const Duration(seconds: 20));
}

/// يحدّث حالة شكوى («staff_update_complaint»).
Future<void> staffUpdateComplaint({
  required String complaintId,
  required String status,
  String? note,
}) {
  return Supabase.instance.client.rpc('staff_update_complaint', params: {
    'p_complaint_id': complaintId,
    'p_status': status,
    'p_note': note,
  }).timeout(const Duration(seconds: 20));
}

/// يعلّم إشعارات مقروءة دفعة واحدة («mark_notifications_read»).
Future<void> staffMarkNotificationsRead(List<String> ids) {
  return Supabase.instance.client
      .rpc('mark_notifications_read', params: {'p_ids': ids})
      .timeout(const Duration(seconds: 20));
}

/// يقفل مهمة («staff_close_task»).
Future<void> staffCloseTask(String taskId) {
  return Supabase.instance.client
      .rpc('staff_close_task', params: {'p_task_id': taskId})
      .timeout(const Duration(seconds: 20));
}

// ---------------------------------------------------------------------------
// Quote builder data — moved out of employee_quote_builder_screens.
// ---------------------------------------------------------------------------

class QuoteBuilderData {
  const QuoteBuilderData({
    required this.requestId,
    required this.orderNumber,
    required this.customerName,
    required this.rooms,
    required this.quotes,
  });

  final String requestId;
  final String orderNumber;
  final String customerName;
  final List<QuoteRoomOption> rooms;
  final List<QuoteSummary> quotes;
}

class QuoteDraftItem {
  QuoteDraftItem({
    this.title = '',
    this.pricingMethod = '',
    this.basisLine = '',
    this.qty = 1,
    this.unit = '',
    this.unitPrice = 0,
    this.storeys = 1,
    this.kind = 'unit',
  });

  String title;
  String pricingMethod;
  String basisLine;
  double qty;
  String unit;
  double unitPrice;
  int storeys;
  String kind;

  double get lineTotal => (qty * unitPrice * (storeys < 1 ? 1 : storeys));
}

class QuoteDraftMaterial {
  QuoteDraftMaterial({this.name = '', this.code = '', this.kind = ''});

  String name;
  String code;
  String kind;
}

class QuoteDraftData {
  const QuoteDraftData({
    required this.quoteId,
    required this.roomName,
    required this.versionId,
    required this.status,
    required this.offerNumber,
    required this.items,
    required this.materials,
    required this.paymentTerms,
    required this.warrantyTerms,
    required this.executionPeriod,
    required this.exclusions,
    required this.pricingConfidence,
    required this.depositPercent,
    required this.total,
  });

  final String quoteId;
  final String roomName;
  final String? versionId;
  final String status;
  final String offerNumber;
  final List<QuoteDraftItem> items;
  final List<QuoteDraftMaterial> materials;
  final String paymentTerms;
  final String warrantyTerms;
  final String executionPeriod;
  final String exclusions;
  final String? pricingConfidence;
  final int? depositPercent;
  final double total;

  bool get isEditable => versionId == null || status == 'draft';
}

// --- providers -----------------------------------------------------------

final quoteBuilderProvider =
    FutureProvider.family<QuoteBuilderData, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('id, rooms, customer_id')
      .eq('id', orderId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));

  // Staff read profiles for the customers they work with (20261208000029).
  var customerName = '';
  final customerId = req?['customer_id'] as String?;
  if (customerId != null) {
    final p = await client
        .from('profiles')
        .select('full_name')
        .eq('id', customerId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
    customerName = (p?['full_name'] as String? ?? '').trim();
  }

  final rooms = <QuoteRoomOption>[];
  try {
    final rows = await client
        .from('request_rooms')
        .select('id, sort, categories(name_ar)')
        .eq('request_id', orderId)
        .order('sort')
        .timeout(const Duration(seconds: 20));
    for (final r in rows) {
      final cat = (r['categories'] as Map?)?.cast<String, dynamic>();
      final name = (cat?['name_ar'] as String? ?? '').trim();
      if (name.isNotEmpty) {
        rooms.add(QuoteRoomOption(
          name: name,
          requestRoomId: r['id'] as String?,
        ));
      }
    }
  } catch (_) {
    // No request_rooms rows is normal for a single-room request.
  }
  final payloadRooms = (req?['rooms'] as List?) ?? const [];
  for (final r in payloadRooms) {
    final name = ((r as Map)['name_ar'] as String? ?? '').trim();
    if (name.isEmpty) continue;
    if (rooms.any((x) => x.name == name)) continue;
    rooms.add(QuoteRoomOption(name: name));
  }

  final quotes = <QuoteSummary>[];
  final qRows = await client
      .from('quotes')
      .select('id, room_name, current_version_id, created_at')
      .eq('request_id', orderId)
      .order('created_at')
      .timeout(const Duration(seconds: 20));
  if (qRows.isNotEmpty) {
    final ids = [for (final q in qRows) q['id'] as String];
    final vRows = await client
        .from('quote_versions')
        .select('id, quote_id, status, offer_number, total, version_no')
        .inFilter('quote_id', ids)
        .order('version_no')
        .timeout(const Duration(seconds: 20));
    for (final q in qRows) {
      final qid = q['id'] as String;
      final current = q['current_version_id'] as String?;
      Map<String, dynamic>? v;
      for (final row in vRows) {
        if (row['id'] == current) {
          v = row;
          break;
        }
      }
      v ??= vRows.where((row) => row['quote_id'] == qid).fold<Map<String, dynamic>?>(
          null, (acc, row) => row);
      quotes.add(QuoteSummary(
        quoteId: qid,
        roomName: (q['room_name'] as String? ?? '').trim(),
        status: v?['status'] as String? ?? 'draft',
        offerNumber: v?['offer_number'] as String? ?? '',
        total: (v?['total'] as num?)?.toDouble() ?? 0,
        versionId: v?['id'] as String?,
      ));
    }
  }

  return QuoteBuilderData(
    requestId: orderId,
    orderNumber: orderId.length >= 6
        ? orderId.replaceAll('-', '').substring(0, 6).toUpperCase()
        : orderId,
    customerName: customerName,
    rooms: rooms,
    quotes: quotes,
  );
});

final quoteDraftProvider =
    FutureProvider.family<QuoteDraftData, String>((ref, quoteId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final q = await client
      .from('quotes')
      .select('id, room_name, current_version_id')
      .eq('id', quoteId)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));
  final versionId = q?['current_version_id'] as String?;

  Map<String, dynamic>? v;
  if (versionId != null) {
    v = await client
        .from('quote_versions')
        .select('id, status, offer_number, total, payment_terms, '
            'warranty_terms, execution_period, exclusions_ar, '
            'pricing_confidence, deposit_percent')
        .eq('id', versionId)
        .maybeSingle()
        .timeout(const Duration(seconds: 20));
  }

  final items = <QuoteDraftItem>[];
  final materials = <QuoteDraftMaterial>[];
  if (versionId != null) {
    final iRows = await client
        .from('quote_items')
        .select('title, kind, pricing_method, basis_line, qty, unit, '
            'unit_price, storeys, sort')
        .eq('version_id', versionId)
        .order('sort')
        .timeout(const Duration(seconds: 20));
    for (final r in iRows) {
      items.add(QuoteDraftItem(
        title: r['title'] as String? ?? '',
        kind: r['kind'] as String? ?? 'unit',
        pricingMethod: r['pricing_method'] as String? ?? '',
        basisLine: r['basis_line'] as String? ?? '',
        qty: (r['qty'] as num?)?.toDouble() ?? 1,
        unit: r['unit'] as String? ?? '',
        unitPrice: (r['unit_price'] as num?)?.toDouble() ?? 0,
        storeys: (r['storeys'] as num?)?.toInt() ?? 1,
      ));
    }
    final mRows = await client
        .from('quote_materials')
        .select('name_ar, code, kind, sort')
        .eq('version_id', versionId)
        .order('sort')
        .timeout(const Duration(seconds: 20));
    for (final r in mRows) {
      materials.add(QuoteDraftMaterial(
        name: r['name_ar'] as String? ?? '',
        code: r['code'] as String? ?? '',
        kind: r['kind'] as String? ?? '',
      ));
    }
  }

  return QuoteDraftData(
    quoteId: quoteId,
    roomName: (q?['room_name'] as String? ?? '').trim(),
    versionId: versionId,
    status: v?['status'] as String? ?? 'draft',
    offerNumber: v?['offer_number'] as String? ?? '',
    items: items,
    materials: materials,
    paymentTerms: v?['payment_terms'] as String? ?? '',
    warrantyTerms: v?['warranty_terms'] as String? ?? '',
    executionPeriod: v?['execution_period'] as String? ?? '',
    exclusions: v?['exclusions_ar'] as String? ?? '',
    pricingConfidence: v?['pricing_confidence'] as String?,
    depositPercent: (v?['deposit_percent'] as num?)?.toInt(),
    total: (v?['total'] as num?)?.toDouble() ?? 0,
  );
});

// ---------------------------------------------------------------------------
// Quote builder actions.
// ---------------------------------------------------------------------------

/// ينشئ عرض سعر جديد لطلب («staff_create_quote») ويرجّع id بتاعه.
Future<String> staffCreateQuote({
  required String requestId,
  String? roomName,
  String? requestRoomId,
}) async {
  final id = await Supabase.instance.client
      .rpc<dynamic>('staff_create_quote', params: {
        'p_request_id': requestId,
        'p_room_name': roomName,
        'p_request_room_id': requestRoomId,
      })
      .timeout(const Duration(seconds: 20));
  return id as String;
}

/// يحفظ عرض سعر كامل ويرجّع version id («staff_save_quote»).
Future<String> staffSaveQuote({
  required String requestId,
  required String quoteId,
  String? roomName,
  required List<Map<String, dynamic>> items,
  required List<Map<String, dynamic>> materials,
  required String executionPeriod,
  required String warrantyTerms,
  required String paymentTerms,
  required String exclusions,
  String? pricingConfidence,
  int? depositPercent,
}) async {
  final versionId = await Supabase.instance.client
      .rpc<dynamic>('staff_save_quote', params: {
        'p_request_id': requestId,
        'p_quote_id': quoteId,
        'p_room_name': roomName,
        'p_items': items,
        'p_materials': materials,
        'p_execution_period': executionPeriod,
        'p_warranty_terms': warrantyTerms,
        'p_payment_terms': paymentTerms,
        'p_exclusions': exclusions,
        'p_pricing_confidence': pricingConfidence,
        'p_deposit_percent': depositPercent,
      })
      .timeout(const Duration(seconds: 25));
  return versionId as String;
}

/// يبعت نسخة العرض للعميل («staff_send_quote»).
Future<void> staffSendQuote(String versionId) {
  return Supabase.instance.client
      .rpc<void>('staff_send_quote', params: {'p_version_id': versionId})
      .timeout(const Duration(seconds: 25));
}

/// يفتح نسخة جديدة من العرض («staff_new_quote_version»).
Future<void> staffNewQuoteVersion(String quoteId) {
  return Supabase.instance.client
      .rpc<dynamic>('staff_new_quote_version', params: {'p_quote_id': quoteId})
      .timeout(const Duration(seconds: 20));
}

class QuoteRoomOption {
  const QuoteRoomOption({required this.name, this.requestRoomId});

  final String name;
  final String? requestRoomId;
}

class QuoteSummary {
  const QuoteSummary({
    required this.quoteId,
    required this.roomName,
    required this.status,
    required this.offerNumber,
    required this.total,
    required this.versionId,
  });

  final String quoteId;
  final String roomName;
  final String status;
  final String offerNumber;
  final double total;
  final String? versionId;

  bool get isDraft => status == 'draft';
  String get statusAr => switch (status) {
        'draft' => 'مسودة',
        'sent' => 'مرسل',
        'accepted' => 'معتمد',
        'rejected' => 'مرفوض',
        'expired' => 'منتهي',
        'superseded' => 'مستبدل',
        'cancelled' => 'ملغي',
        _ => '—',
      };
}

/// يحفظ بنود عرض السعر بس («staff_save_quote» بالحد الأدنى).
Future<void> staffSaveQuoteItems({
  required String requestId,
  required List<Map<String, dynamic>> items,
}) {
  return Supabase.instance.client.rpc('staff_save_quote', params: {
    'p_request_id': requestId,
    'p_items': items,
  });
}

/// يضبط مدة الضمان على الطلب.
Future<void> staffSetWarrantyMonths(String requestId, int months) {
  return Supabase.instance.client
      .from('requests')
      .update({'warranty_months': months})
      .eq('id', requestId);
}

/// يعلّم بند في العرض («staff_set_item_check»).
Future<void> staffSetItemCheck({
  required String itemId,
  required String kind,
  required String status,
}) {
  return Supabase.instance.client.rpc('staff_set_item_check', params: {
    'p_quote_item_id': itemId,
    'p_kind': kind,
    'p_status': status,
  }).timeout(const Duration(seconds: 20));
}

/// يصدر عقد الطلب من العرض المقبول («issue_order_contract»).
Future<void> staffIssueOrderContract(String orderId) {
  return Supabase.instance.client
      .rpc('issue_order_contract', params: {'p_request_id': orderId})
      .timeout(const Duration(seconds: 20));
}

/// يبعت تذكير توقيع العقد للعميل في محادثة الطلب.
Future<void> staffSendContractReminder(String orderId) async {
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);
  final conv = await client
      .rpc('ensure_request_conversation', params: {'p_request_id': orderId})
      .timeout(wait);
  await client.rpc('send_chat_message', params: {
    'p_conversation_id': conv,
    'p_body':
        'تذكير: العقد مستني توقيعك — افتح التطبيق وكمّل الخطوات عشان نبدأ التنفيذ.',
  }).timeout(wait);
}

/// يعتمد أو يرفض إثبات دفع («staff_review_payment_proof»).
Future<void> staffReviewPaymentProof({
  required String proofId,
  required bool approve,
  String? reason,
}) {
  return Supabase.instance.client.rpc('staff_review_payment_proof', params: {
    'p_proof_id': proofId,
    'p_approve': approve,
    'p_reason': approve ? null : reason,
  }).timeout(const Duration(seconds: 20));
}

/// يسجّل تقييم العميل على الطلب («submit_order_review»).
Future<void> staffSubmitOrderReview({
  required String requestId,
  required List<String> notesAr,
  Map<String, dynamic>? change,
}) {
  return Supabase.instance.client.rpc('submit_order_review', params: {
    'p_request_id': requestId,
    'p_notes_ar': notesAr,
    'p_change': change,
  });
}

/// يسجّل تسليم الطلب للعميل («staff_record_delivery»).
Future<void> staffRecordDelivery(String requestId, {int? warrantyMonths}) {
  return Supabase.instance.client.rpc('staff_record_delivery', params: {
    'p_request_id': requestId,
    'p_warranty_months': warrantyMonths,
  });
}

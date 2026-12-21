import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../staff_journey_v2.dart';
import '../staff_money_rules.dart';
import '../staff_labels.dart';
import '../staff_realtime.dart';

part 'employee_repository_review.dart';
part 'employee_repository_flow_comm.dart';
part 'employee_repository_verification.dart';
part 'employee_repository_units.dart';
part 'employee_repository_board.dart';
part 'employee_repository_unit_detail.dart';
part 'employee_repository_pins.dart';
part 'employee_repository_photo_actions.dart';
part 'employee_repository_comm_actions.dart';
part 'employee_repository_quote_builder.dart';
part 'employee_repository_quote_actions.dart';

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
  ref.watch(staffOrdersTickProvider);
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
    for (final r in custRows as List) (r as Map)['id']: (r)['customer_id'],
  };
  final custIds = [
    for (final c in custOf.values)
      if (c is String && c.isNotEmpty) c,
  ];

  // نسخ العروض بتتقرا لعروض الطلبات المعروضة بس.
  final quoteRows = await client
      .from('quotes')
      .select('id, request_id, current_version_id')
      .inFilter('request_id', ids)
      .timeout(const Duration(seconds: 20));
  final quoteIds = [
    for (final q in quoteRows as List) (q as Map)['id'] as String,
  ];

  final results = await Future.wait([
    custIds.isEmpty
        ? Future.value(const <Map<String, dynamic>>[])
        : client.from('profiles').select('id, full_name, area').inFilter('id', custIds),
    client.from('categories').select('id, name_ar'),
    Future.value(quoteRows),
    quoteIds.isEmpty
        ? Future.value(const <dynamic>[])
        : client
            .from('quote_versions')
            .select('id, quote_id, status, total')
            .inFilter('quote_id', quoteIds),
    client.from('order_payments')
        .select('request_id, amount_egp, state')
        .inFilter('request_id', ids),
    client.from('order_contracts')
        .select('request_id, delivery_date, total_egp, deposit_egp')
        .inFilter('request_id', ids),
    client.from('conversations')
        .select('id, request_id')
        .inFilter('request_id', ids)
        .eq('type', 'request'),
    client.from('order_stages')
        .select('request_id, stage_key, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client.from('production_stage_defs').select('key, name_ar, position').order('position'),
  ]);

  // آخر رسالة لكل محادثة من محادثات الطلبات المعروضة بس.
  final convIds = [
    for (final c in results[6]) (c as Map)['id'] as String,
  ];
  final msgRows = convIds.isEmpty
      ? const <Map<String, dynamic>>[]
      : [
          for (final m in await client
              .from('messages')
              .select('conversation_id, body, created_at')
              .inFilter('conversation_id', convIds)
              .order('created_at', ascending: false)
              .limit(600)
              .timeout(const Duration(seconds: 20)) as List)
            Map<String, dynamic>.from(m as Map),
        ];

  final profiles = {for (final p in results[0]) (p as Map)['id']: p};
  final cats = {for (final c in results[1]) (c as Map)['id']: c};
  final quotes = results[2];
  final versions = results[3];
  // الطلب ممكن يكون فيه عرض لكل أوضة، فالإجمالي مجموع نسخ العروض كلها.
  final quotesByRequest = <String, List>{};
  for (final q in quotes) {
    final m = q as Map;
    quotesByRequest
        .putIfAbsent(m['request_id'] as String, () => [])
        .add(m);
  }
  final totalByRequest = <String, double>{
    for (final e in quotesByRequest.entries)
      e.key: sumCurrentVersionTotals(e.value, versions),
  };
  final paidByReq = <String, double>{};
  for (final p in results[4]) {
    final m = p as Map;
    if (m['state'] == 'paid') {
      paidByReq[m['request_id'] as String] =
          (paidByReq[m['request_id']] ?? 0) +
              ((m['amount_egp'] as num?)?.toDouble() ?? 0);
    }
  }
  final deliveryByReq = {
    for (final c in results[5])
      (c as Map)['request_id'] as String:
          DateTime.tryParse('${(c)['delivery_date']}'),
  };
  final contractByReq = {
    for (final c in results[5] as List)
      (c as Map)['request_id'] as String: Map<String, dynamic>.from(c as Map),
  };
  final convByReq = {
    for (final c in results[6]) (c as Map)['request_id']: (c)['id'],
  };
  final lastMsgByConv = <String, Map<String, dynamic>>{};
  for (final mm in msgRows) {
    lastMsgByConv.putIfAbsent(mm['conversation_id'] as String, () => mm);
  }
  final stageByReq = <String, String>{};
  final stageNames = {
    for (final d in results[8])
      (d as Map)['key']: (d)['name_ar'],
  };
  for (final s in results[7]) {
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
    final cust = custId == null ? null : profiles[custId];
    final catId = m['category_id'];
    final cat = catId == null ? null : cats[catId];
    // العقد بيحدد الرقم بعد التعاقد، والعروض قبله.
    final total = orderTotal(
        contract: contractByReq[id], quotesTotal: totalByRequest[id] ?? 0);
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
      sizeText: sizeAr(w, d, h),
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
    this.customerId = '',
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

  /// profiles.id بتاع العميل — بنستخدمه في «طلبات سابقة».
  final String customerId;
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

/// عدد الطلبات السابقة لنفس العميل (غير الطلب اللي فاتحه دلوقتي).
/// لو القاعدة رفضت أو الشبكة وقعت، الشاشة بتعرض «—» ومش بتكسر.
final customerPriorOrdersProvider = FutureProvider.autoDispose
    .family<int, ({String customerId, String orderId})>((ref, key) async {
  final client = Supabase.instance.client;
  final rows = await client
      .from('requests')
      .select('id')
      .eq('customer_id', key.customerId)
      .neq('id', key.orderId)
      .timeout(const Duration(seconds: 15));
  return (rows as List).length;
});

final employeeOrderDetailProvider =
    FutureProvider.family<EmployeeOrderDetail, String>((ref, id) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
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
      sizeText: sizeAr(w, d, h),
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
  final defs = await client.from('production_stage_defs').select('key, name_ar, position').order('position').timeout(const Duration(seconds: 20));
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
    customerId: req['customer_id'] as String? ?? '',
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
    // بدون order صريح، القاعدة بترجّع الصفوف بترتيبها الفيزيائي، والـupdate
    // اللي في migration ٢٣ بيخلي الترتيب ده مش مضمون (اتشاف معكوس على الديف).
    stageSteps: [
      for (final d in ([...(defs as List)]
          ..sort((a, b) => stageRankAr((a as Map)['key']?.toString())
              .compareTo(stageRankAr((b as Map)['key']?.toString())))))
        (
          names[(d as Map)['key']] as String? ?? '',
          done.contains((d)['key']) ? 'done' : 'pending',
        ),
    ],
  );
});

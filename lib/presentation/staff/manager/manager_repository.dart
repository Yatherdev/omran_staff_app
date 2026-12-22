import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/staff_error_codes.dart';
import '../../../data/auth_repository.dart';
import '../employee/employee_repository.dart';
import '../staff_journey_v2.dart';
import '../staff_money_rules.dart';
import '../staff_realtime.dart';

part 'manager_repository_money.dart';
part 'manager_repository_actions.dart';

/// Manager data layer — every read the M-screens need.
/// The manager reads all requests/tasks/payments; he never signs anything off.

final managerDashboardProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  ref.watch(staffMoneyTickProvider);
  final client = Supabase.instance.client;

  final monthStart = DateTime(DateTime.now().year, DateTime.now().month);
  final results = await Future.wait([
    client
        .from('requests')
        .select('id, order_number, status, customer_id, created_at')
        .eq('draft', false)
        .order('created_at', ascending: false)
        .limit(8),
    client
        .from('requests')
        .select('id, status')
        .eq('draft', false),
    client
        .from('order_payments')
        .select('amount_egp, state, paid_at, created_at')
        .eq('state', 'paid'),
    client
        .from('quote_versions')
        .select('id, quote_id, status, total'),
    client.from('quotes').select('id, request_id, current_version_id'),
  ]);

  final recent = results[0] as List;
  final allReq = results[1] as List;
  final payments = results[2] as List;
  final versions = results[3] as List;
  final quotes = results[4] as List;

  double monthRevenue = 0, monthCollected = 0;
  for (final p in payments) {
    final m = p as Map;
    final at = DateTime.tryParse(m['paid_at']?.toString() ??
        m['created_at']?.toString() ?? '');
    final amt = (m['amount_egp'] as num?)?.toDouble() ?? 0;
    if (at != null &&
        at.isAfter(monthStart.subtract(const Duration(days: 1)))) {
      monthCollected += amt;
    }
  }
  // revenue ≈ current-version totals of non-draft requests this month
  final quoteByRequest = <String, String>{};
  for (final q in quotes) {
    final m = q as Map;
    quoteByRequest[m['request_id'] as String] =
        m['current_version_id']?.toString() ?? '';
  }
  final verById = {for (final v in versions) (v as Map)['id']: v};
  for (final q in quotes) {
    final m = q as Map;
    final v = verById[m['current_version_id']];
    if (v == null) continue;
    final req = allReq.firstWhere(
        (r) => (r as Map)['id'] == m['request_id'],
        orElse: () => const {});
    final created = DateTime.tryParse(
        (req as Map?)?['created_at']?.toString() ?? '');
    if (created != null &&
        created.isAfter(monthStart.subtract(const Duration(days: 1)))) {
      monthRevenue += (v['total'] as num?)?.toDouble() ?? 0;
    }
  }

  // open orders count + recent rows joined to profiles
  final openCount = allReq.where((r) {
    final s = (r as Map)['status']?.toString() ?? '';
    return !const {'delivered', 'closed', 'cancelled', 'rejected'}.contains(s);
  }).length;

  final custIds = [
    for (final r in recent)
      if ((r as Map)['customer_id'] != null) (r)['customer_id'] as String
  ];
  final profiles = custIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', custIds).timeout(const Duration(seconds: 10));
  final nameOf = {
    for (final p in profiles) (p as Map)['id']: p['full_name']
  };

  // إجمالي كل طلب = إجمالي نسخة العرض الحالية. الشاشة كانت بتطبع صفر
  // لكل صف، فالمدير كان بيقرا عمود «الإجمالي» كله أصفار.
  final totalByRequest = <String, double>{};
  for (final q in quotes) {
    final m = q as Map;
    final v = verById[m['current_version_id']];
    if (v == null) continue;
    final total = (v['total'] as num?)?.toDouble();
    if (total != null) totalByRequest[m['request_id'] as String] = total;
  }

  return {
    'monthRevenue': monthRevenue,
    'monthCollected': monthCollected,
    'openCount': openCount,
    'recent': [
      for (final r in recent)
        {
          ...Map<String, dynamic>.from(r as Map),
          'customer_name': nameOf[(r)['customer_id']],
          'total_egp': totalByRequest[(r)['id']],
        }
    ],
  };
});

/// M-10/M-11: tasks inbox.
final managerTasksProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final rows = await client.rpc('staff_list_tasks',
      params: {'p_status': 'open', 'p_limit': 100});
  final tasks = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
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
    for (final t in tasks)
      {...t, 'order_number': numOf[t['request_id']]}
  ];
});

/// رقم الصفحة المطلوبة في قايمة طلبات المدير.
final managerOrdersPageProvider = StateProvider<int>((ref) => 1);

/// في طلبات أقدم لسه ما اتحمّلتش؟
final managerOrdersHasMoreProvider = Provider<bool>((ref) {
  final page = ref.watch(managerOrdersPageProvider);
  final count = ref.watch(managerOrdersProvider).valueOrNull?.length ?? 0;
  return count >= page * staffOrdersPageSize;
});

/// M-12: all orders (not just assigned).
final managerOrdersProvider = FutureProvider<List<EmployeeOrder>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final page = ref.watch(managerOrdersPageProvider);
  final client = Supabase.instance.client;

  final rows = await client
      .from('requests')
      .select('''
        id, order_number, status, category_id,
        size_mode, width_cm, depth_cm, height_cm, area_text,
        staff_first_action_at, created_at, submitted_at, customer_id
      ''')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .range(0, page * staffOrdersPageSize - 1)
      .timeout(const Duration(seconds: 10));
  if ((rows as List).isEmpty) return const [];
  final ids = [for (final r in rows) (r as Map)['id'] as String];

  final results = await Future.wait([
    client.from('profiles').select('id, full_name').inFilter('id', [
      for (final r in rows)
        if ((r as Map)['customer_id'] != null)
          (r as Map)['customer_id'] as String
    ]),
    client.from('categories').select('id, name_ar'),
    client.from('quotes').select('id, request_id, current_version_id'),
    client.from('quote_versions').select('id, quote_id, status, total'),
    client.from('order_payments')
        .select('request_id, amount_egp, state')
        .inFilter('request_id', ids),
    client.from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
  ]);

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
      (c as Map)['request_id']: DateTime.tryParse(
          (c)['delivery_date']?.toString() ?? '')
  };

  final out = <EmployeeOrder>[];
  for (final r in rows) {
    final m = r as Map;
    final id = m['id'] as String;
    final cust = profiles[m['customer_id']];
    final cat = cats[m['category_id']];
    final q = quoteByRequest[id];
    final total = (q?['total'] as num?)?.toDouble() ?? 0;
    final del = deliveryByReq[id];
    final late = del != null &&
        del.isBefore(DateTime.now()) &&
        m['status'] != 'delivered';
    final daysLate =
        late ? DateTime.now().difference(del).inDays : 0;
    final size = switch (m['size_mode']) {
      'fixed' => '${m['width_cm'] ?? ''}×${m['depth_cm'] ?? ''}×${m['height_cm'] ?? ''}',
      _ => m['area_text']?.toString() ?? '',
    };
    out.add(EmployeeOrder(
      id: id,
      orderNumber: m['order_number'] as String? ?? '',
      customerName: cust?['full_name'] as String? ?? '',
      categoryName: cat?['name_ar'] as String? ?? '',
      areaText: m['area_text']?.toString() ?? '',
      sizeText: size,
      total: total,
      paid: paidByReq[id] ?? 0,
      status: m['status'] as String? ?? '',
      stageLabel: '',
      lastMessage: '',
      lastMessageAt: null,
      isLate: late,
      daysLate: daysLate,
      staffFirstActionAt:
          DateTime.tryParse(m['staff_first_action_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
          DateTime.now(),
    ));
  }
  return out;
});

/// M-13..M-18: one order detail for the manager (not limited to
/// assigned_staff_id like the employee detail provider).
final managerOrderProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('''
        id, order_number, status, customer_id, category_id,
        size_mode, width_cm, depth_cm, height_cm, area_text, notes,
        budget_min, budget_max,
        level, place_ready, budget_band, needs, priorities,
        needs_inspection, inspection_note, quote_is_final,
        staff_first_action_at, created_at, submitted_at, warranty_months,
        profiles!requests_customer_id_fkey(full_name, phone, area)
      ''')
      .eq('id', id)
      .single().timeout(const Duration(seconds: 10));

  final ids = [id];
  // الطلب ممكن يكون فيه عرض لكل أوضة.
  final quoteRows = await client
      .from('quotes')
      .select('id, current_version_id')
      .eq('request_id', id)
      .timeout(const Duration(seconds: 10));
  final quoteIds = [
    for (final q in quoteRows as List) (q as Map)['id'] as String,
  ];
  final results = await Future.wait<dynamic>([
    client.from('categories').select('id, name_ar').eq('id',
        req['category_id'] ?? ''),
    Future.value(quoteRows),
    quoteIds.isEmpty
        ? Future.value(const <dynamic>[])
        : client
            .from('quote_versions')
            .select('id, version_no, status, total, valid_until, deposit_percent, deposit_egp')
            .inFilter('quote_id', quoteIds),
    client.from('order_payments')
        .select('id, request_id, kind, amount_egp, method, state, paid_at')
        .inFilter('request_id', ids),
    client.from('request_photos').select('id, storage_path, kind, created_at')
        .eq('request_id', id)
        .order('created_at'),
    client.from('request_status_history')
        .select('from_status, to_status, reason, created_at, profiles!request_status_history_changed_by_fkey(full_name)')
        .eq('request_id', id)
        .order('created_at'),
    client.from('order_contracts')
        .select('''
          id, contract_number, total_egp, deposit_egp, balance_egp,
          product_line_ar, lead_days, delivery_date, warranty_months,
          replacement_days, terms_ar, issued_at, signed_at,
          signature_name_ar, signature_device
        ''')
        .eq('request_id', id)
        .maybeSingle(),
    client.from('bookings')
        .select('id, kind, scheduled_at, status, address_ar, note, staff_note, '
            'outcome_note, requested_by, completed_at')
        .eq('request_id', id)
        .order('scheduled_at', ascending: false)
        .limit(1)
        .maybeSingle(),
    client.from('order_reviews').select('id, round, reviewed_at')
        .eq('request_id', id)
        .order('round', ascending: false)
        .limit(1)
        .maybeSingle(),
    client.from('request_field_values')
        .select('field_key, label_ar, value_cm, source, sort')
        .eq('request_id', id)
        .order('sort'),
    client.from('request_rooms')
        .select('sort, category_id, categories(name_ar)')
        .eq('request_id', id)
        .order('sort'),
    client.from('deliveries')
        .select('''
          id, delivered_at, warranty_start, warranty_months, rating, review,
          outstanding_amount_egp, reviewed_by, review_notes, review_requested_at,
          decision, decided_by, decision_reason
        ''')
        .eq('request_id', id)
        .maybeSingle(),
  ]);

  final catList = results[0] as List? ?? const [];
  final quoteList = results[1] as List? ?? const [];
  final cat = catList.isEmpty ? null : catList.first;
  final quote = quoteList.isEmpty ? null : quoteList.first;
  final versions = results[2] as List;
  final curVer = versions.firstWhere(
      (v) => (v as Map)['id'] == quote?['current_version_id'],
      orElse: () => const {});
  // إجمالي الطلب = مجموع نسخ العروض الحالية لكل الأوض.
  final quoteTotal = sumCurrentVersionTotals(quoteList, versions);
  final paid = (results[3] as List)
      .where((p) => (p as Map)['state'] == 'paid')
      .fold<double>(0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
  final photos = results[4] as List;
  final history = results[5] as List;
  final contract = results[6];
  final booking = results[7];
  final review = results[8];
  final fieldValues = results[9] as List;
  final rooms = results[10] as List;
  final delivery = results[11];

  List<String> strList(dynamic v) => [
        if (v is List)
          for (final e in v)
            if (e != null) e.toString(),
      ];

  final profile = req['profiles'] as Map<String, dynamic>?;
  return {
    'order': req,
    'category_name': cat?['name_ar'],
    'customer_name': profile?['full_name'],
    'phone': profile?['phone'],
    'area': profile?['area'],
    'quote': quote,
    'version': curVer,
    'versions': versions,
    'quote_total': quoteTotal,
    'paid': paid,
    'payments': results[3],
    'photos': photos,
    'history': history,
    'contract': contract,
    'booking': booking,
    'review': review,
    'delivery': delivery,
    'field_groups': buildRequestFieldGroups(fieldValues, rooms),
    'journey': {
      'level': req['level'],
      'place_ready': req['place_ready'],
      'budget_band': req['budget_band'],
      'needs': strList(req['needs']),
      'priorities': strList(req['priorities']),
    },
  };
});

/// M-19: quote list (all quotes with current version).
final managerQuotesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final quotes = await client
      .from('quotes')
      .select('id, request_id, current_version_id, created_at')
      .order('created_at', ascending: false)
      .limit(100).timeout(const Duration(seconds: 10));
  if ((quotes as List).isEmpty) return const [];
  final qids = [for (final q in quotes) (q as Map)['id'] as String];
  final vers = await client
      .from('quote_versions')
      .select('id, quote_id, status, total, version_no, valid_until')
      .inFilter('quote_id', qids).timeout(const Duration(seconds: 10));
  final reqIds = [for (final q in quotes) (q as Map)['request_id'] as String];
  final reqs = await client
      .from('requests')
      .select('id, order_number, customer_id')
      .inFilter('id', reqIds).timeout(const Duration(seconds: 10));
  final custIds = [
    for (final r in reqs as List)
      if ((r as Map)['customer_id'] != null) (r)['customer_id'] as String
  ];
  final profiles = custIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', custIds).timeout(const Duration(seconds: 10));
  final nameOf = {
    for (final p in profiles) (p as Map)['id']: p['full_name']
  };
  final reqOf = {for (final r in reqs as List) (r as Map)['id']: r};
  final verOf = {for (final v in vers as List) (v as Map)['quote_id']: v};

  return [
    for (final q in quotes)
      {
        ...Map<String, dynamic>.from(q as Map),
        'version': verOf[q['id']],
        'order_number':
            (reqOf[q['request_id']])?['order_number'],
        'customer_name': nameOf[(reqOf[q['request_id']])?['customer_id']],
      }
  ];
});
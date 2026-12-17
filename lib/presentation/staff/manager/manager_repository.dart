import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../employee/employee_repository.dart';
import '../staff_journey_v2.dart';
import '../staff_realtime.dart';

/// Manager data layer — every read the M-screens need.
/// The manager reads all requests/tasks/payments; he never signs anything off.

final managerDashboardProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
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
  final openReqIds = [for (final r in allReq) (r as Map)['id'] as String];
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
    return !const {'delivered', 'cancelled', 'rejected'}.contains(s);
  }).length;

  final custIds = [
    for (final r in recent)
      if ((r as Map)['customer_id'] != null) (r as Map)['customer_id'] as String
  ];
  final profiles = custIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', custIds).timeout(const Duration(seconds: 20));
  final nameOf = {
    for (final p in profiles as List) (p as Map)['id']: p['full_name']
  };

  return {
    'monthRevenue': monthRevenue,
    'monthCollected': monthCollected,
    'openCount': openCount,
    'recent': [
      for (final r in recent)
        {
          ...Map<String, dynamic>.from(r as Map),
          'customer_name': nameOf[(r as Map)['customer_id']],
        }
    ],
  };
});

/// M-10/M-11: tasks inbox.
final managerTasksProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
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
      .inFilter('id', reqIds).timeout(const Duration(seconds: 20));
  final numOf = {
    for (final r in reqs as List) (r as Map)['id']: r['order_number']
  };
  return [
    for (final t in tasks)
      {...t, 'order_number': numOf[t['request_id']]}
  ];
});

/// M-12: all orders (not just assigned).
final managerOrdersProvider = FutureProvider<List<EmployeeOrder>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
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
      .limit(100).timeout(const Duration(seconds: 20));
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
          (c as Map)['delivery_date']?.toString() ?? '')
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
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('''
        id, order_number, status, customer_id, category_id,
        size_mode, width_cm, depth_cm, height_cm, area_text, notes,
        budget_min, budget_max,
        level, place_ready, budget_band, needs, priorities,
        staff_first_action_at, created_at, submitted_at, warranty_months,
        profiles!requests_customer_id_fkey(full_name, phone, area)
      ''')
      .eq('id', id)
      .single().timeout(const Duration(seconds: 20));

  final ids = [id];
  final results = await Future.wait([
    client.from('categories').select('id, name_ar').eq('id',
        req['category_id'] ?? ''),
    client.from('quotes').select('id, current_version_id').eq('request_id', id),
    client.from('quote_versions').select('id, status, total, valid_until')
        .eq('quote_id', (await client.from('quotes').select('id').eq('request_id', id).maybeSingle())?['id'] ?? ''),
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
        .select('id, kind, scheduled_at, status')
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
  ]);

  final catList = results[0] as List? ?? const [];
  final quoteList = results[1] as List? ?? const [];
  final cat = catList.isEmpty ? null : catList.first;
  final quote = quoteList.isEmpty ? null : quoteList.first;
  final versions = results[2] as List;
  final curVer = versions.firstWhere(
      (v) => (v as Map)['id'] == quote?['current_version_id'],
      orElse: () => const {});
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
    'paid': paid,
    'payments': results[3],
    'photos': photos,
    'history': history,
    'contract': contract,
    'booking': booking,
    'review': review,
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
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final quotes = await client
      .from('quotes')
      .select('id, request_id, current_version_id, created_at')
      .order('created_at', ascending: false)
      .limit(100).timeout(const Duration(seconds: 20));
  if ((quotes as List).isEmpty) return const [];
  final qids = [for (final q in quotes) (q as Map)['id'] as String];
  final vers = await client
      .from('quote_versions')
      .select('id, quote_id, status, total, version_no, valid_until')
      .inFilter('quote_id', qids).timeout(const Duration(seconds: 20));
  final reqIds = [for (final q in quotes) (q as Map)['request_id'] as String];
  final reqs = await client
      .from('requests')
      .select('id, order_number, customer_id')
      .inFilter('id', reqIds).timeout(const Duration(seconds: 20));
  final custIds = [
    for (final r in reqs as List)
      if ((r as Map)['customer_id'] != null) (r as Map)['customer_id'] as String
  ];
  final profiles = custIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', custIds).timeout(const Duration(seconds: 20));
  final nameOf = {
    for (final p in profiles as List) (p as Map)['id']: p['full_name']
  };
  final reqOf = {for (final r in reqs as List) (r as Map)['id']: r};
  final verOf = {for (final v in vers as List) (v as Map)['quote_id']: v};

  return [
    for (final q in quotes)
      {
        ...Map<String, dynamic>.from(q as Map),
        'version': verOf[q['id']],
        'order_number':
            (reqOf[q['request_id']] as Map?)?['order_number'],
        'customer_name': nameOf[(reqOf[q['request_id']] as Map?)?['customer_id']],
      }
  ];
});

// ---------------------------------------------------------------------------
// Payments / proofs / refunds (M-27..M-31, M-57..M-60)
// ---------------------------------------------------------------------------

/// All order_payments joined with request number + customer name.
final managerPaymentsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('order_payments')
      .select('id, request_id, kind, amount_egp, method, deposit_percent, state, reject_reason, paid_at, created_at')
      .order('created_at', ascending: false)
      .limit(500).timeout(const Duration(seconds: 20));
  final pays = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  final reqIds = [for (final p in pays) p['request_id'] as String];
  final reqs = reqIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final r in await client
              .from('requests')
              .select('id, order_number, customer_id')
              .inFilter('id', reqIds) as List)
            Map<String, dynamic>.from(r as Map),
        ];
  final reqOf = {for (final r in reqs) r['id']: r};
  final custIds = [for (final r in reqs) r['customer_id'] as String];
  final custs = custIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final p in await client
              .from('profiles')
              .select('id, full_name')
              .inFilter('id', custIds) as List)
            Map<String, dynamic>.from(p as Map),
        ];
  final nameOf = {for (final c in custs) c['id']: c['full_name']};
  return [
    for (final p in pays)
      {
        ...p,
        'order_number': reqOf[p['request_id']]?['order_number'],
        'customer_name':
            nameOf[reqOf[p['request_id']]?['customer_id']],
      }
  ];
});

/// All payment_proofs joined with their payment + request info.
final managerProofsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('payment_proofs')
      .select('id, payment_id, storage_path, reference, state, reject_reason, created_at')
      .order('created_at', ascending: false)
      .limit(300).timeout(const Duration(seconds: 20));
  final proofs = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  final payIds = [for (final p in proofs) p['payment_id'] as String];
  final pays = payIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final r in await client
              .from('order_payments')
              .select('id, request_id, kind, amount_egp, method, state')
              .inFilter('id', payIds) as List)
            Map<String, dynamic>.from(r as Map),
        ];
  final payOf = {for (final p in pays) p['id']: p};
  final reqIds = [for (final p in pays) p['request_id'] as String];
  final reqs = reqIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final r in await client
              .from('requests')
              .select('id, order_number, customer_id')
              .inFilter('id', reqIds) as List)
            Map<String, dynamic>.from(r as Map),
        ];
  final reqOf = {for (final r in reqs) r['id']: r};
  final custIds = [for (final r in reqs) r['customer_id'] as String];
  final custs = custIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final p in await client
              .from('profiles')
              .select('id, full_name')
              .inFilter('id', custIds) as List)
            Map<String, dynamic>.from(p as Map),
        ];
  final nameOf = {for (final c in custs) c['id']: c['full_name']};
  return [
    for (final pr in proofs)
      {
        ...pr,
        'payment': payOf[pr['payment_id']],
        'order_number':
            reqOf[(payOf[pr['payment_id']] as Map?)?['request_id']]
                ?['order_number'],
        'customer_name': nameOf[reqOf
            [(payOf[pr['payment_id']] as Map?)?['request_id']]
            ?['customer_id']],
      }
  ];
});

/// All order_refunds joined with order number via payment -> request.
final managerRefundsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('order_refunds')
      .select('id, payment_id, amount_egp, reason, created_at')
      .order('created_at', ascending: false).timeout(const Duration(seconds: 20));
  final refunds = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  final payIds = [for (final r in refunds) r['payment_id'] as String];
  final pays = payIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final r in await client
              .from('order_payments')
              .select('id, request_id')
              .inFilter('id', payIds) as List)
            Map<String, dynamic>.from(r as Map),
        ];
  final reqIdOf = {for (final p in pays) p['id']: p['request_id']};
  final reqIds = [for (final p in pays) p['request_id'] as String];
  final nums = reqIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final r in await client
              .from('requests')
              .select('id, order_number')
              .inFilter('id', reqIds) as List)
            Map<String, dynamic>.from(r as Map),
        ];
  final numOf = {for (final r in nums) r['id']: r['order_number']};
  return [
    for (final r in refunds)
      {
        ...r,
        'order_number': numOf[reqIdOf[r['payment_id']]],
      }
  ];
});

/// M-32: margin % per quote — computed from quote_items +
/// quote_item_costs on the quote's current version.
/// Returns quote_id -> margin percent (null when no cost data).
final managerQuoteMarginsProvider =
    FutureProvider<Map<String, double?>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final quotes = await client
      .from('quotes')
      .select('id, request_id, current_version_id')
      .not('current_version_id', 'is', null).timeout(const Duration(seconds: 20));
  final out = <String, double?>{};
  for (final q in quotes as List) {
    final m = q as Map;
    final vid = m['current_version_id'] as String?;
    if (vid == null) continue;
    try {
      final items = await client
          .from('quote_items')
          .select('id, qty, line_total')
          .eq('version_id', vid).timeout(const Duration(seconds: 20));
      if ((items as List).isEmpty) continue;
      final ids = [for (final i in items) (i as Map)['id'] as String];
      final costs = await client
          .from('quote_item_costs')
          .select('item_id, unit_cost')
          .inFilter('item_id', ids).timeout(const Duration(seconds: 20));
      final costOf = {
        for (final c in costs as List)
          (c as Map)['item_id'] as String:
              ((c as Map)['unit_cost'] as num?)?.toDouble() ?? 0,
      };
      var sell = 0.0, cost = 0.0;
      var hasCost = false;
      for (final i in items) {
        final im = i as Map;
        sell += (im['line_total'] as num?)?.toDouble() ?? 0;
        final cid = im['id'] as String;
        if (costOf.containsKey(cid)) {
          hasCost = true;
          cost += costOf[cid]! * ((im['qty'] as num?)?.toDouble() ?? 1);
        }
      }
      out[m['id'] as String] =
          hasCost && sell > 0 ? ((sell - cost) / sell) * 100 : null;
    } catch (_) {
      out[m['id'] as String] = null;
    }
  }
  return out;
});

/// Quote line items for one version + staff-only cost join.
final quoteItemsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, versionId) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('quote_items')
      .select('id, kind, title, qty, unit, unit_price, line_total, color_id, availability_status, feasibility_status')
      .eq('version_id', versionId)
      .order('id').timeout(const Duration(seconds: 20));
  final items = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];

  // Staff-only cost join (view_purchase_price / view_margin).
  // Empty for users without the permission — rows stay '—'.
  Map<String, Map<String, dynamic>> costs = {};
  try {
    if (items.isNotEmpty) {
      final ids = [for (final i in items) i['id'] as String];
      final costRows = await client
          .from('quote_item_costs')
          .select('item_id, unit_cost, margin_note')
          .inFilter('item_id', ids).timeout(const Duration(seconds: 20));
      costs = {
        for (final c in costRows as List)
          (c as Map)['item_id'] as String: Map<String, dynamic>.from(c),
      };
    }
  } catch (_) {
    costs = {};
  }
  return [
    for (final i in items)
      {
        ...i,
        'cost_total': costs[i['id']]?['unit_cost'] != null
            ? (costs[i['id']]!['unit_cost'] as num) * ((i['qty'] as num?) ?? 1)
            : null,
        'margin_pct': (() {
          final lt = (i['line_total'] as num?)?.toDouble() ?? 0;
          final uc = costs[i['id']]?['unit_cost'];
          if (uc == null || lt <= 0) return null;
          final ct = (uc as num) * ((i['qty'] as num?) ?? 1);
          return ((lt - ct) / lt) * 100;
        })(),
      }
  ];
});

/// M-21 booking slots: free slots per day for the next 14 days.
final managerSlotsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final client = Supabase.instance.client;
  final today = DateTime.now();
  // One call per day for the next 14 days; group by day.
  final byDay = <String, Map<String, dynamic>>{};
  await Future.wait([
    for (var i = 0; i < 14; i++)
      () async {
        final day = DateTime(today.year, today.month, today.day + i);
        final rows = await client.rpc('get_free_booking_slots', params: {
          'p_date': day.toIso8601String().substring(0, 10),
          'p_kind': 'visit',
        });
        var free = 0, booked = 0, cap = 0;
        for (final r in rows as List) {
          final m = r as Map;
          free += ((m['capacity'] as num?)?.toInt() ?? 0) -
              ((m['booked'] as num?)?.toInt() ?? 0);
          booked += (m['booked'] as num?)?.toInt() ?? 0;
          cap += (m['capacity'] as num?)?.toInt() ?? 0;
        }
        byDay[day.toIso8601String().substring(0, 10)] = {
          'day': day,
          'free': free > 0,
          'slots': free,
          'booked': booked,
          'capacity': cap,
        };
      }(),
  ]);
  final keys = byDay.keys.toList()..sort();
  String weekday(DateTime d) {
    const days = [
      'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس',
      'الجمعة', 'السبت', 'الأحد'
    ];
    return days[d.weekday - 1];
  }

  return [
    for (final k in keys)
      {
        'label':
            '${weekday(byDay[k]!['day'] as DateTime)} ${(byDay[k]!['day'] as DateTime).day}/${(byDay[k]!['day'] as DateTime).month}',
        'free': byDay[k]!['free'],
        'slots': byDay[k]!['slots'],
      }
  ];
});

/// Payments aggregate for the reports screen (M-57).
final managerReportPaymentsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final rows = await Supabase.instance.client
      .from('order_payments')
      .select('amount_egp, state, method, paid_at, created_at')
      .order('created_at', ascending: false)
      .limit(500).timeout(const Duration(seconds: 20));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

/// Workshop working hours for slot settings (M-40).
final managerWorkingHoursProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);
  final rows = await Supabase.instance.client
      .from('workshop_working_hours')
      .select('*')
      .order('weekday').timeout(const Duration(seconds: 20));
  const days = [
    'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء',
    'الخميس', 'الجمعة', 'السبت'
  ];
  return [
    for (final r in rows as List)
      {
        ...Map<String, dynamic>.from(r as Map),
        'day_ar': days[((r as Map)['weekday'] as num?)?.toInt() ?? 0 % 7],
      }
  ];
});

// ---------------------------------------------------------------------------
// Manager actions — RPCs and small writes the manager screens trigger.
// ---------------------------------------------------------------------------

/// ينشئ حساب موظف («admin_create_staff» — owner-only).
Future<void> adminCreateStaff({
  required String email,
  required String password,
  required String fullName,
  required String role,
  String? employeeCode,
}) {
  return Supabase.instance.client
      .rpc('admin_create_staff', params: {
        'p_email': email,
        'p_password': password,
        'p_full_name': fullName,
        'p_role': role,
        'p_employee_code': employeeCode,
      })
      .timeout(const Duration(seconds: 20));
}

/// يحدّث حساب موظف («admin_update_staff»).
Future<void> adminUpdateStaff({
  required String profileId,
  required String fullName,
  String? email,
  String? password,
  required String employeeCode,
  String? phone,
  List<String>? roles,
}) {
  return Supabase.instance.client
      .rpc('admin_update_staff', params: {
        'p_profile_id': profileId,
        'p_full_name': fullName,
        'p_email': email,
        'p_password': password,
        'p_employee_code': employeeCode,
        'p_phone': phone,
        'p_roles': roles,
      })
      .timeout(const Duration(seconds: 20));
}

/// يفعّل/يعطّل حساب موظف.
Future<void> staffSetMemberActive(String profileId, bool active) {
  return Supabase.instance.client
      .from('staff_members')
      .update({'is_active': active})
      .eq('profile_id', profileId)
      .timeout(const Duration(seconds: 20));
}

/// يلاقي طلب برقم الطلب.
Future<Map<String, dynamic>?> managerFindRequestByOrderNumber(
    String orderNumber) async {
  final req = await Supabase.instance.client
      .from('requests')
      .select('id, order_number')
      .eq('order_number', orderNumber)
      .maybeSingle()
      .timeout(const Duration(seconds: 20));
  return req == null ? null : Map<String, dynamic>.from(req);
}

/// الدفعات المدفوعة لطلب («order_payments» بـ state = paid).
Future<List<Map<String, dynamic>>> managerPaidPaymentsForRequest(
    String requestId) async {
  final rows = await Supabase.instance.client
      .from('order_payments')
      .select('id, kind, amount_egp, state')
      .eq('request_id', requestId)
      .eq('state', 'paid')
      .timeout(const Duration(seconds: 20));
  return [
    for (final r in rows as List) Map<String, dynamic>.from(r as Map),
  ];
}

/// يسجّل استرداد على دفعة مدفوعة.
Future<void> managerInsertRefund({
  required String paymentId,
  required double amount,
  required String reason,
  required String createdBy,
}) {
  return Supabase.instance.client.from('order_refunds').insert({
        'payment_id': paymentId,
        'amount_egp': amount,
        'reason': reason,
        'created_by': createdBy,
      }).timeout(const Duration(seconds: 20));
}

/// يعلّم دفعة كمدفوعة («staff_mark_payment_paid»).
Future<void> staffMarkPaymentPaid({
  required String paymentId,
  required String method,
}) {
  return Supabase.instance.client.rpc('staff_mark_payment_paid', params: {
    'p_payment_id': paymentId,
    'p_method': method,
  });
}

/// يأكّد أو يلغي حجز («staff_confirm_booking»).
Future<void> staffConfirmBooking({
  required String bookingId,
  required bool confirm,
}) {
  return Supabase.instance.client.rpc('staff_confirm_booking', params: {
    'p_booking_id': bookingId,
    'p_confirm': confirm,
  });
}

/// يراجع تسليم غير مدفوع («staff_review_unpaid_delivery»).
Future<void> staffReviewUnpaidDelivery({
  required String deliveryId,
  required String notes,
}) {
  return Supabase.instance.client.rpc('staff_review_unpaid_delivery', params: {
    'p_delivery_id': deliveryId,
    'p_notes': notes,
  });
}

/// ينقل حالة الطلب («transition_request_status»).
Future<void> staffTransitionRequestStatus({
  required String requestId,
  required String to,
  String? reason,
}) {
  return Supabase.instance.client.rpc('transition_request_status', params: {
    'p_request_id': requestId,
    'p_to': to,
    'p_reason': reason,
  });
}

/// يقفل طلب استرجاع كلمة سر («resolve_password_reset»).
Future<void> resolvePasswordReset({
  required String requestId,
  required String newPassword,
}) {
  return Supabase.instance.client
      .rpc<dynamic>('resolve_password_reset', params: {
        'p_request_id': requestId,
        'p_new_password': newPassword,
      })
      .timeout(const Duration(seconds: 20));
}

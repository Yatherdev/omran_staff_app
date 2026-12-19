part of 'manager_repository.dart';

// ---------------------------------------------------------------------------
// Payments / proofs / refunds (M-27..M-31, M-57..M-60)
// ---------------------------------------------------------------------------

/// All order_payments joined with request number + customer name.
final managerPaymentsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffMoneyTickProvider);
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
  ref.watch(staffMoneyTickProvider);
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
  ref.watch(staffMoneyTickProvider);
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
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  // العروض اللي ليها نسخة حالية، وبعدها بنود كل النسخ وتكاليفها في قراءتين.
  final quotes = await client
      .from('quotes')
      .select('id, current_version_id')
      .not('current_version_id', 'is', null)
      .timeout(wait);
  final versionOf = {
    for (final q in quotes as List)
      (q as Map)['id'] as String: (q)['current_version_id'] as String,
  };
  final out = <String, double?>{for (final id in versionOf.keys) id: null};
  if (versionOf.isEmpty) return out;

  final items = await client
      .from('quote_items')
      .select('id, version_id, qty, line_total')
      .inFilter('version_id', versionOf.values.toList())
      .timeout(wait);
  if ((items as List).isEmpty) return out;
  final itemIds = [for (final i in items) (i as Map)['id'] as String];
  final costs = await client
      .from('quote_item_costs')
      .select('item_id, unit_cost')
      .inFilter('item_id', itemIds)
      .timeout(wait);
  final costOf = {
    for (final c in costs as List)
      (c as Map)['item_id'] as String:
          ((c)['unit_cost'] as num?)?.toDouble() ?? 0,
  };

  final sellByVersion = <String, double>{};
  final costByVersion = <String, double>{};
  final hasCostByVersion = <String, bool>{};
  for (final i in items) {
    final im = i as Map;
    final vid = im['version_id'] as String;
    final line = (im['line_total'] as num?)?.toDouble() ?? 0;
    sellByVersion[vid] = (sellByVersion[vid] ?? 0) + line;
    final cid = im['id'] as String;
    if (costOf.containsKey(cid)) {
      hasCostByVersion[vid] = true;
      costByVersion[vid] = (costByVersion[vid] ?? 0) +
          costOf[cid]! * ((im['qty'] as num?)?.toDouble() ?? 1);
    }
  }
  for (final entry in versionOf.entries) {
    final vid = entry.value;
    final sell = sellByVersion[vid] ?? 0;
    final cost = costByVersion[vid] ?? 0;
    out[entry.key] = hasCostByVersion[vid] == true && sell > 0
        ? ((sell - cost) / sell) * 100
        : null;
  }
  return out;
});

/// Quote line items for one version + staff-only cost join.
final quoteItemsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, versionId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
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
  // الفتحات بتتقرا وقت فتح الشاشة، مش مع كل تغيير في القاعدة.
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
  ref.watch(staffMoneyTickProvider);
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
  ref.watch(staffOrdersTickProvider);
  final rows = await Supabase.instance.client
      .from('workshop_working_hours')
      .select('weekday, opens_at, closes_at, slot_minutes, capacity_per_slot')
      .order('weekday').timeout(const Duration(seconds: 20));
  const days = [
    'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء',
    'الخميس', 'الجمعة', 'السبت'
  ];
  final byDay = {
    for (final r in rows as List)
      ((r as Map)['weekday'] as num).toInt(): Map<String, dynamic>.from(r),
  };
  // يوم من غير صف = اليوم مقفول (زي ما القاعدة بتقول).
  return [
    for (var d = 0; d < 7; d++)
      {
        'weekday': d,
        'day_ar': days[d],
        'opens_at': byDay[d]?['opens_at'],
        'closes_at': byDay[d]?['closes_at'],
        'slot_minutes': byDay[d]?['slot_minutes'],
        'capacity_per_slot': byDay[d]?['capacity_per_slot'],
        'open': byDay[d] != null,
      }
  ];
});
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
      .select('id, request_id, kind, amount_egp, paid_egp, method, deposit_percent, state, reject_reason, paid_at, created_at, verified_by')
      .order('created_at', ascending: false)
      .limit(500).timeout(const Duration(seconds: 10));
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
  // أسماء العملاء + أسماء اللي أكّدوا الدفعة: نفس النداء، مش استعلام تاني.
  final custIds = [for (final r in reqs) r['customer_id'] as String];
  final verifierIds = [
    for (final p in pays)
      if ('${p['verified_by'] ?? ''}'.isNotEmpty) '${p['verified_by']}',
  ];
  final profileIds = <String>{...custIds, ...verifierIds}.toList();
  final profs = profileIds.isEmpty
      ? <Map<String, dynamic>>[]
      : [
          for (final p in await client
              .from('profiles')
              .select('id, full_name')
              .inFilter('id', profileIds) as List)
            Map<String, dynamic>.from(p as Map),
        ];
  final nameOf = {for (final c in profs) c['id']: c['full_name']};
  return [
    for (final p in pays)
      {
        ...p,
        'order_number': reqOf[p['request_id']]?['order_number'],
        'customer_id': reqOf[p['request_id']]?['customer_id'],
        'customer_name':
            nameOf[reqOf[p['request_id']]?['customer_id']],
        'verified_by_name': nameOf[p['verified_by']],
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
      .limit(300).timeout(const Duration(seconds: 10));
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
      .order('created_at', ascending: false).timeout(const Duration(seconds: 10));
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

/// هوامش نسخة عرض واحدة — من `staff_quote_margins` في القاعدة.
/// مفيش حساب في الدارت: الأرقام والتحذيرات بتيجي من نفس الدالة اللي
/// بتطبق بوابة `view_margin` وبتقول كام بند من غير تكلفة.
class QuoteMargins {
  const QuoteMargins({
    required this.canViewCost,
    required this.marginPercent,
    required this.marginEgp,
    required this.revenueTotal,
    required this.itemsWithoutCost,
    required this.costCoverage,
    this.items = const [],
    this.transport = 0,
    this.installation = 0,
  });

  final bool canViewCost;
  final double? marginPercent;
  final double? marginEgp;
  final double? revenueTotal;
  final int itemsWithoutCost;

  /// تغطية التكلفة زي ما الدالة بترجّعها: نسبة، أو نص زي `items_only`
  /// لما التكلفة متسجلة على البنود بس. نص عرض، مش رقم.
  final String? costCoverage;

  /// بنود العرض بهوامشها زي ما الدالة بترجّعها في `items`
  /// (item_id, title, qty, line_total, margin_egp, margin_percent, cost_known).
  final List<Map<String, dynamic>> items;

  /// نقل وتركيب: جزء من إجمالي الإيراد ومش هامش بند.
  final double transport;
  final double installation;

  /// مجموع هوامش البنود زي ما الدالة بترجّعها.
  double get itemsMarginEgp => items.fold<double>(
      0, (a, it) => a + ((it['margin_egp'] is num) ? numOr(it['margin_egp']) : 0));
}

/// قراءة رد `staff_quote_margins` — الدالة بترجّع أرقام ونصوص في نفس الكائن
/// (`cost_coverage` ممكن تبقى `items_only`)، فأي حاجة مش رقم بترجع null بدل
/// ما ترمي TypeError وتوقّع شاشة الهوامش كلها.
QuoteMargins quoteMarginsFromJson(Map<dynamic, dynamic> raw) {
  final totals = (raw['totals'] as Map?) ?? const {};
  double? numOf(Object? v) =>
      v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
  String? textOf(Object? v) {
    if (v == null) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  return QuoteMargins(
    canViewCost: raw['can_view_cost'] == true,
    marginPercent: numOf(totals['margin_percent']),
    marginEgp: numOf(totals['margin_egp']),
    revenueTotal: numOf(totals['revenue_total']),
    itemsWithoutCost: intOrNull(totals['items_without_cost']) ?? 0,
    costCoverage: textOf(totals['cost_coverage']),
    items: [
      for (final it in (raw['items'] as List?) ?? const [])
        if (it is Map) it.cast<String, dynamic>(),
    ],
    transport: numOf(totals['transport']) ?? 0,
    installation: numOf(totals['installation']) ?? 0,
  );
}

final quoteMarginsProvider =
    FutureProvider.family<QuoteMargins?, String>((ref, versionId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  if (versionId.isEmpty) return null;
  final raw = await Supabase.instance.client.rpc<dynamic>(
    'staff_quote_margins',
    params: {'p_version_id': versionId},
  ).timeout(const Duration(seconds: 10));
  if (raw is! Map) return null;
  return quoteMarginsFromJson(raw);
});

/// M-32: هامش كل عرض — النداء بيتعمل لنسخة كل عرض حالية.
/// بيتخزن quote_id → النسبة (null لما التكلفة مش معروفة أو مش مسموح).
final managerQuoteMarginsProvider =
    FutureProvider<Map<String, double?>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final quotes = await Supabase.instance.client
      .from('quotes')
      .select('id, current_version_id')
      .not('current_version_id', 'is', null)
      .timeout(const Duration(seconds: 10));
  final out = <String, double?>{
    for (final q in quotes as List) (q as Map)['id'] as String: null,
  };
  if (out.isEmpty) return out;
  final versionOf = {
    for (final q in quotes) (q as Map)['id'] as String:
        (q)['current_version_id'] as String,
  };
  final results = await Future.wait([
    for (final entry in versionOf.entries)
      ref
          .watch(quoteMarginsProvider(entry.value).future)
          .then((m) => MapEntry(entry.key, m?.marginPercent))
          .catchError((Object _) => MapEntry(entry.key, null)),
  ]);
  for (final r in results) {
    out[r.key] = r.value;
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
      .order('id').timeout(const Duration(seconds: 10));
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
          .inFilter('item_id', ids).timeout(const Duration(seconds: 10));
      costs = {
        for (final c in costRows as List)
          (c as Map)['item_id'] as String: Map<String, dynamic>.from(c),
      };
    }
  } catch (error) {
    // الصلاحية مش موجودة = مفيش تكلفة تتعرض والصفوف تفضل «—» زي الأول.
    // أي خطأ تاني لازم يبان: شاشة هامش بتكلفة صفر معناها أرباح غلط.
    if (!staffErrorIsPermission(error)) rethrow;
    costs = {};
  }
  return [
    for (final i in items)
      {
        ...i,
        'cost_total': costs[i['id']]?['unit_cost'] != null
            ? numOr(costs[i['id']]!['unit_cost']) * numOr(i['qty'], 1)
            : null,
        'margin_pct': (() {
          final lt = numOrNull(i['line_total']) ?? 0;
          final uc = costs[i['id']]?['unit_cost'];
          if (uc == null || lt <= 0) return null;
          final ct = numOr(uc) * numOr(i['qty'], 1);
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
          free += (intOrNull(m['capacity']) ?? 0) -
              (intOrNull(m['booked']) ?? 0);
          booked += intOrNull(m['booked']) ?? 0;
          cap += intOrNull(m['capacity']) ?? 0;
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

/// تقرير الدفعات (M-57): التجميع في القاعدة على كل الصفوف.
///
/// قبل كده الشاشة كانت بتقرا أول ٥٠٠ دفعة بس وتجمعها في التطبيق — أول ما
/// الدفعات تعدّي ٥٠٠ الرقم يبقى ناقص. staff_report_payments بترجّع نفس
/// الأرقام محسوبة على الجدول كله، ومعاها آخر ٢٠ دفعة للعرض.
final managerReportSummaryProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffMoneyTickProvider);
  final res = await Supabase.instance.client
      .rpc<dynamic>('staff_report_payments')
      .timeout(const Duration(seconds: 10));
  if (res is Map) return Map<String, dynamic>.from(res);
  return <String, dynamic>{};
});

/// Workshop working hours for slot settings (M-40).
final managerWorkingHoursProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final rows = await Supabase.instance.client
      .from('workshop_working_hours')
      .select('weekday, opens_at, closes_at, slot_minutes, capacity_per_slot')
      .order('weekday').timeout(const Duration(seconds: 10));
  const days = [
    'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء',
    'الخميس', 'الجمعة', 'السبت'
  ];
  final byDay = {
    for (final r in rows as List)
      intOr((r as Map)['weekday']): Map<String, dynamic>.from(r),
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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/staff_error_codes.dart';
import '../../../data/auth_repository.dart';
import '../staff_realtime.dart';
import '../../../core/num_parse.dart';

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

/// M-34: orders in production (in_production / ready_for_delivery) with
/// current stage and contract delivery date.
final managerProductionProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  final client = Supabase.instance.client;
  final reqs = await client
      .from('requests')
      .select('id, order_number, status, customer_id, created_at')
      .inFilter('status', ['in_production', 'ready_for_delivery'])
      .eq('draft', false)
      .order('created_at');
  if ((reqs as List).isEmpty) return const [];
  final ids = [for (final r in reqs) (r as Map)['id'] as String];
  final results = await Future.wait([
    client.from('profiles').select('id, full_name').inFilter('id', [
      for (final r in reqs)
        if ((r as Map)['customer_id'] != null)
          (r as Map)['customer_id'] as String
    ]),
    client.from('categories').select('id, name_ar'),
    client.from('requests').select('id, category_id').inFilter('id', ids),
    client.from('order_stages')
        .select('request_id, stage_key, expected_on, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client.from('production_stage_defs').select('key, name_ar, position').order('position'),
    client.from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
  ]);
  final nameOf = {
    for (final p in results[0] as List) (p as Map)['id']: p['full_name']
  };
  final custOf = {
    for (final r in reqs)
      (r as Map)['id']: nameOf[(r as Map)['customer_id']]
  };
  final catOfReq = {
    for (final r in results[2] as List) (r as Map)['id']: r['category_id']
  };
  final cats = await client
      .from('categories')
      .select('id, name_ar')
      .inFilter('id', [
        for (final c in catOfReq.values)
          if (c != null) c as String
      ]);
  final catName = {for (final c in cats as List) (c as Map)['id']: c['name_ar']};
  final stageNames = {
    for (final d in results[4] as List) (d as Map)['key']: d['name_ar']
  };
  // latest stage row per request
  final latestStage = <String, Map>{};
  for (final s in results[3] as List) {
    final m = s as Map;
    latestStage.putIfAbsent(m['request_id'] as String, () => m);
  }
  final delOf = {
    for (final c in results[5] as List) (c as Map)['request_id']: c['delivery_date']
  };
  return [
    for (final r in reqs)
      {
        ...(r as Map),
        'customer_name': custOf[r['id']],
        'category_name': catName[catOfReq[r['id']]],
        'stage_key': latestStage[r['id']]?['stage_key'],
        'stage_name': stageNames[latestStage[r['id']]?['stage_key']],
        'delivery_date': delOf[r['id']],
      }
  ];
});

/// M-37/M-38: bookings with customer names.
final managerBookingsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  final client = Supabase.instance.client;
  // `*` مش قايمة أعمدة: الأعمدة الجديدة (confirmed_by · rescheduled_at)
  // بتنزل مع الداتا من غير ما الاستعلام يكسر لو لسه ما اتعملتش.
  final rows = await client
      .from('bookings')
      .select('*')
      .order('scheduled_at', ascending: false)
      .limit(200).timeout(const Duration(seconds: 10));
  final bookings = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  final custIds = [for (final b in bookings) b['customer_id'] as String];
  final profiles = custIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('profiles')
          .select('id, full_name, phone')
          .inFilter('id', custIds).timeout(const Duration(seconds: 10));
  final nameOf = {for (final p in profiles) (p as Map)['id']: p};
  final reqIds = [
    for (final b in bookings)
      if (b['request_id'] != null) b['request_id'] as String
  ];
  final reqs = reqIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('requests')
          .select(
              'id, order_number, status, needs_inspection, inspection_note, '
              'lat, lng')
          .inFilter('id', reqIds).timeout(const Duration(seconds: 10));
  // مين أكّد الميعاد ومين نفّذه — من الأعمدة الجديدة.
  final staffIds = {
    for (final b in bookings)
      if (b['confirmed_by'] != null) b['confirmed_by'] as String,
    for (final b in bookings)
      if (b['completed_by'] != null) b['completed_by'] as String,
  }.toList();
  final confs = staffIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', staffIds).timeout(const Duration(seconds: 10));
  final confOf = {for (final c in confs) (c as Map)['id']: c};
  final numOf = {for (final r in reqs) r['id']: r['order_number']};
  final reqOf = {for (final r in reqs) r['id']: r};
  return [
    for (final b in bookings)
      {
        ...b,
        'customer_name': (nameOf[b['customer_id']])?['full_name'],
        'phone': (nameOf[b['customer_id']])?['phone'],
        'order_number': numOf[b['request_id']],
        // سبب انتظار الطلب: بيبان في كارت الحجز عشان الموظف يعرف ليه
        // المعاينة مطلوبة من غير ما يفتح الطلب.
        'needs_inspection': reqOf[b['request_id']]?['needs_inspection'],
        'inspection_note': reqOf[b['request_id']]?['inspection_note'],
        'request_status': reqOf[b['request_id']]?['status'],
        // إحداثيات الطلب — بتفتح الخريطة للورشة عند المعاينة.
        'confirmed_by_name': (confOf[b['confirmed_by']])?['full_name'],
        // مين عمل المعاينة — العمود بيوصل بعد الـmigration، ولو لسه
        // مش موجود الكارت بيستغنى عن السطر بدل ما يطبع «—».
        'completed_by_name': (confOf[b['completed_by']])?['full_name'],
        'completed_at': b['completed_at'],
        'outcome_note': b['outcome_note'],
        'rescheduled_at': b['rescheduled_at'],
        'confirmed_at': b['confirmed_at'],
        'lat': reqOf[b['request_id']]?['lat'],
        'lng': reqOf[b['request_id']]?['lng'],
      }
  ];
});

/// M-41: all conversations with last message + request link.
final managerConversationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final convs = await client
      .from('conversations')
      .select('id, request_id, customer_id, status, updated_at')
      .order('updated_at', ascending: false)
      .limit(100).timeout(const Duration(seconds: 10));
  final list = [for (final c in convs as List) Map<String, dynamic>.from(c as Map)];
  final reqIds = [
    for (final c in list)
      if (c['request_id'] != null) c['request_id'] as String
  ];
  final custIds = [
    for (final c in list)
      if (c['customer_id'] != null) c['customer_id'] as String,
  ];
  final results = await Future.wait([
    reqIds.isEmpty
        ? Future.value(<dynamic>[])
        : client
            .from('requests')
            .select('id, order_number, status')
            .inFilter('id', reqIds),
    custIds.isEmpty
        ? Future.value(<dynamic>[])
        : client.from('profiles').select('id, full_name').inFilter('id', custIds),
  ]);
  final numOf = {for (final r in results[0]) (r as Map)['id']: r['order_number']};
  final nameOf = {for (final p in results[1]) (p as Map)['id']: p['full_name']};
  return [
    for (final c in list)
      {
        ...c,
        'order_number': numOf[c['request_id']],
        'customer_name': nameOf[c['customer_id']],
      }
  ];
});

/// M-44..M-47: deliveries with request/customer/payment joins.
final managerDeliveriesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('deliveries')
      .select('''
        id, request_id, customer_id, delivered_at, rating, review,
        warranty_months, warranty_start, warranty_end,
        outstanding_amount_egp, review_requested_at, review_notes,
        decision, decided_at
      ''')
      .order('delivered_at', ascending: false)
      .limit(100).timeout(const Duration(seconds: 10));
  final dels = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  final reqIds = [for (final d in dels) d['request_id'] as String];
  final custIds = [for (final d in dels) d['customer_id'] as String];
  final results = await Future.wait([
    reqIds.isEmpty
        ? Future.value(<dynamic>[])
        : client.from('requests').select('id, order_number').inFilter('id', reqIds),
    custIds.isEmpty
        ? Future.value(<dynamic>[])
        : client.from('profiles').select('id, full_name').inFilter('id', custIds),
    reqIds.isEmpty
        ? Future.value(<dynamic>[])
        : client
            .from('order_payments')
            .select('request_id, amount_egp, state')
            .inFilter('request_id', reqIds),
    reqIds.isEmpty
        ? Future.value(<dynamic>[])
        : client
            .from('order_contracts')
            .select('request_id, total_egp')
            .inFilter('request_id', reqIds),
  ]);
  final numOf = {for (final r in results[0]) (r as Map)['id']: r['order_number']};
  final statusOf = {for (final r in results[0]) (r as Map)['id']: r['status']};
  final nameOf = {for (final p in results[1]) (p as Map)['id']: p['full_name']};
  final contractTotal = {
    for (final c in results[3])
      (c as Map)['request_id'] as String: numOrNull(c['total_egp']),
  };
  final paidOf = <String, double>{};
  for (final p in results[2]) {
    final m = p as Map;
    if (m['state'] == 'paid') {
      paidOf[m['request_id'] as String] =
          (paidOf[m['request_id']] ?? 0) +
          (numOrNull(m['amount_egp']) ?? 0);
    }
  }
  return [
    for (final d in dels)
      {
        ...d,
        'order_number': numOf[d['request_id']],
        'customer_name': nameOf[d['customer_id']],
        // حالة الطلب نفسه — التابين («اتسلّم» و«مقفولة») بيفرّقوا بيها.
        'request_status': statusOf[d['request_id']],
        'paid': paidOf[d['request_id']] ?? 0,
        'contract_total': contractTotal[d['request_id']],
      }
  ];
});

/// ضمان الوحدة (order_warranties) + ضمان التسليم القديم، مدموجين.
///
/// التسليم بيكتب صف لكل وحدة في `order_warranties` (اسم البند والمدة)،
/// والضمان القديم في `deliveries.warranty_end` على الطلب كله. الدالة دي
/// نقية عشان تتست من غير شبكة، وقاعدة الدمج:
/// - أي ضمان انتهى (أو تاريخه مش مفهوم) بيتشال.
/// - لو الطلب عنده ضمانات وحدات، صف التسليم القديم بتاعه بيتشال عشان
///   مايتعدش مرتين.
/// - الترتيب بالأقرب انتهاءً.
List<Map<String, dynamic>> mergeWarrantiesAr({
  required List<Map<String, dynamic>> units,
  required List<Map<String, dynamic>> deliveries,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final out = <Map<String, dynamic>>[];
  final requestsWithUnits = <String>{};

  for (final u in units) {
    final end = DateTime.tryParse(u['ends_on']?.toString() ?? '');
    if (end == null || end.isBefore(today)) continue;
    final req = u['request_id']?.toString() ?? '';
    if (req.isNotEmpty) requestsWithUnits.add(req);
    out.add({
      'request_id': req,
      'order_number': u['order_number'],
      'customer_name': u['customer_name'],
      'title': (u['title_ar']?.toString().trim().isNotEmpty ?? false)
          ? u['title_ar'].toString()
          : 'الطلب كله',
      'warranty_months': u['months'],
      'warranty_end': u['ends_on'],
      'source': u['source'] ?? 'delivery',
    });
  }

  for (final d in deliveries) {
    final end = DateTime.tryParse(d['warranty_end']?.toString() ?? '');
    if (end == null || end.isBefore(today)) continue;
    if (requestsWithUnits.contains(d['request_id']?.toString() ?? '')) continue;
    out.add({
      'request_id': d['request_id'],
      'order_number': d['order_number'],
      'customer_name': d['customer_name'],
      'title': 'الطلب كله',
      'warranty_months': d['warranty_months'],
      'warranty_end': d['warranty_end'],
      'source': 'delivery',
    });
  }

  out.sort((a, b) => DateTime.parse(a['warranty_end'].toString())
      .compareTo(DateTime.parse(b['warranty_end'].toString())));
  return out;
}

/// M-48: الضمانات السارية — ضمان كل وحدة لو موجود، وإلا ضمان التسليم.
final managerWarrantiesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final all = await ref.watch(managerDeliveriesProvider.future);
  final client = Supabase.instance.client;

  // `order_warranties` مكتوب من التسليم. لو الجدول مش موجود في القاعدة
  // (ميجريشن لسه ما اشتغلتش) الشاشة بتكمل بضمان التسليم بدل ما تقع.
  var units = <Map<String, dynamic>>[];
  try {
    final rows = await client
        .from('order_warranties')
        .select('id, request_id, title_ar, months, starts_on, ends_on, source')
        .order('ends_on', ascending: true)
        .limit(300).timeout(const Duration(seconds: 10));
    units = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  } catch (error) {
    // الجدول مش موجود = بنكمّل بضمان التسليم زي الأول. أي خطأ تاني بيطلع
    // للشاشة، عشان «مفيش ضمانات» مش تبقى هي نفس شكل «القراءة فشلت».
    if (!staffErrorIsMissingSchema(error)) rethrow;
    units = [];
  }

  final numOf = {for (final d in all) d['request_id']: d['order_number']};
  final nameOf = {for (final d in all) d['request_id']: d['customer_name']};
  return mergeWarrantiesAr(
    units: [
      for (final u in units)
        {
          ...u,
          'order_number': numOf[u['request_id']],
          'customer_name': nameOf[u['request_id']],
        }
    ],
    deliveries: all,
    now: DateTime.now(),
  );
});

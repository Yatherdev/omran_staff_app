import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../staff_labels.dart';
import '../staff_realtime.dart';
import '../../../core/num_parse.dart';

/// Production data layer — work orders that entered manufacturing
/// (in_production / ready_for_delivery), stages in order, no money.

class ProductionOrder {
  const ProductionOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.categoryName,
    required this.status,
    required this.stageKey,
    required this.stageName,
    required this.stageDone,
    required this.stageTotal,
    required this.deliveryDate,
    required this.isLate,
    required this.daysLate,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String customerName;
  final String categoryName;
  final String status;
  final String stageKey;
  final String stageName;

  /// كام مرحلة اتسجلت من كام — بيتعرض في الكارت «٢ من ٥».
  final int stageDone;
  final int stageTotal;
  final String deliveryDate;
  final bool isLate;
  final int daysLate;
  final DateTime createdAt;
}

final productionOrdersProvider = FutureProvider<List<ProductionOrder>>((
  ref,
) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final reqs = await client
      .from('requests')
      .select('id, order_number, status, customer_id, category_id, created_at')
      // قرار أحمد: الإنتاج بيشوف من «متعاقد عليه» لحد «اتسلّم».
      // contracted لازم تبقى هنا: أول مرحلة هي اللي بتنقل الطلب لـin_production،
      // فلو مخفية الورشة مش هتقدر تسجّل المرحلة الأولى (حلقة مقفولة).
      .inFilter('status', [
        'contracted',
        'in_production',
        'ready_for_delivery',
        'delivered',
      ])
      .eq('draft', false);
  if ((reqs as List).isEmpty) return const [];
  final ids = [for (final r in reqs) (r as Map)['id'] as String];

  final results = await Future.wait([
    client.from('profiles').select('id, full_name').inFilter('id', [
      for (final r in reqs)
        if ((r as Map)['customer_id'] != null)
          (r as Map)['customer_id'] as String,
    ]),
    client.from('categories').select('id, name_ar'),
    client
        .from('order_stages')
        .select('request_id, stage_key, happened_on, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client.from('production_stage_defs').select('key, name_ar, position'),
    client
        .from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
  ]);

  final nameOf = {
    for (final p in results[0] as List) (p as Map)['id']: p['full_name'],
  };
  final catOfReq = {
    for (final r in reqs) (r as Map)['id']: (r as Map)['category_id'],
  };
  final cats = catOfReq.values.whereType<String>().isEmpty
      ? <dynamic>[]
      : await client
            .from('categories')
            .select('id, name_ar')
            .inFilter('id', catOfReq.values.whereType<String>().toList())
            .timeout(const Duration(seconds: 10));
  final catName = {for (final c in cats) (c as Map)['id']: c['name_ar']};
  final stageNames = {
    for (final d in results[3] as List) (d as Map)['key']: d['name_ar'],
  };
  final latestStage = <String, Map>{};
  final stageDone = <String, int>{};
  for (final s in results[2] as List) {
    final m = s as Map;
    latestStage.putIfAbsent(m['request_id'] as String, () => m);
    final rid = m['request_id'] as String;
    stageDone[rid] = (stageDone[rid] ?? 0) + 1;
  }
  final stageTotal = (results[3] as List).length;
  final delOf = {
    for (final c in results[4] as List)
      (c as Map)['request_id']: (c)['delivery_date']?.toString(),
  };

  final out = <ProductionOrder>[];
  for (final r in reqs) {
    final m = r as Map;
    final id = m['id'] as String;
    final st = latestStage[id];
    final del = DateTime.tryParse(delOf[id] ?? '');
    final late =
        del != null &&
        del.isBefore(DateTime.now()) &&
        m['status'] != 'delivered';
    out.add(
      ProductionOrder(
        id: id,
        orderNumber: m['order_number'] as String? ?? '',
        customerName: nameOf[m['customer_id']]?.toString() ?? '',
        categoryName: catName[catOfReq[id]]?.toString() ?? '',
        status: m['status'] as String? ?? '',
        stageKey: st?['stage_key']?.toString() ?? '',
        // طلب متعاقد عليه ولسه ما بدأش: مينفعش يتقال «في الورشة».
        stageName: st == null
            ? 'مستني البدء'
            : (stageNames[st['stage_key']]?.toString() ??
                  stageNameAr(st['stage_key']?.toString())),
        stageDone: stageDone[id] ?? 0,
        stageTotal: stageTotal,
        deliveryDate: delOf[id] ?? '—',
        isLate: late,
        daysLate: late ? DateTime.now().difference(del).inDays : 0,
        createdAt:
            DateTime.tryParse(m['created_at']?.toString() ?? '') ??
            DateTime.now(),
      ),
    );
  }
  // late first, then newest
  out.sort((a, b) {
    if (a.isLate != b.isLate) return a.isLate ? -1 : 1;
    return b.createdAt.compareTo(a.createdAt);
  });
  return out;
});

/// P-02..P-10: one work order with stages, photos count, contract, payments.
final productionOrderProvider = FutureProvider.family<Map<String, dynamic>, String>((
  ref,
  id,
) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;

  final req = await client
      .from('requests')
      .select('''
        id, order_number, status, customer_id, category_id,
        size_mode, width_cm, depth_cm, height_cm, area_text, notes,
        warranty_months, created_at,
        profiles!requests_customer_id_fkey(full_name, phone, area)
      ''')
      .eq('id', id)
      .single()
      .timeout(const Duration(seconds: 10));

  // بنود كل عروض الطلب (عرض لكل أوضة)، مش عرض واحد.
  final quoteRows = await client
      .from('quotes')
      .select('current_version_id')
      .eq('request_id', id)
      .timeout(const Duration(seconds: 10));
  final versionIds = [
    for (final q in quoteRows as List)
      if ((q as Map)['current_version_id'] != null)
        q['current_version_id'] as String,
  ];

  final results = await Future.wait<dynamic>([
    client
        .from('categories')
        .select('id, name_ar')
        .eq('id', req['category_id'] ?? ''),
    versionIds.isEmpty
        ? Future.value(const <dynamic>[])
        : client
              .from('quote_items')
              .select('id, title, qty, unit, unit_price')
              .inFilter('version_id', versionIds),
    client
        .from('request_photos')
        .select('id, storage_path, kind, slot_key, note')
        .eq('request_id', id)
        .order('sort'),
    client
        .from('order_stages')
        .select(
          'id, stage_key, happened_on, note_ar, created_by, created_at, expected_on, delay_reason',
        )
        .eq('request_id', id)
        .order('created_at'),
    client
        .from('production_stage_defs')
        .select('key, name_ar, position')
        .order('position'),
    client
        .from('order_contracts')
        .select(
          'contract_number, delivery_date, total_egp, deposit_egp, balance_egp, signed_at',
        )
        .eq('request_id', id)
        .maybeSingle(),
    client
        .from('order_payments')
        .select('kind, amount_egp, state')
        .eq('request_id', id),
    client
        .from('deliveries')
        .select(
          'id, delivered_at, outstanding_amount_egp, review_requested_at, '
          'unpaid_authoriser, unpaid_reason, reviewed_by, review_notes, '
          'decided_by, decision, recorded_by',
        )
        .eq('request_id', id)
        .maybeSingle(),
    client
        .from('profiles')
        .select('id, full_name')
        .eq('id', client.auth.currentUser?.id ?? ''),
  ]);

  // خامات الطلب زي ما العميل اختارها: اللون والمصنّع لكل اختيار.
  final materialChoices = <Map<String, dynamic>>[];
  try {
    final choiceRows =
        await client
                .from('request_material_choices')
                .select('id, color_id, manufacturer_id, note, sample_requested')
                .eq('request_id', id)
                .timeout(const Duration(seconds: 10))
            as List;
    final colorIds = [
      for (final c in choiceRows)
        if ((c as Map)['color_id'] != null) c['color_id'] as String,
    ];
    final makerIds = [
      for (final c in choiceRows)
        if ((c as Map)['manufacturer_id'] != null)
          c['manufacturer_id'] as String,
    ];
    final colors = colorIds.isEmpty
        ? const <dynamic>[]
        : await client
                  .from('material_colors')
                  .select('id, code, name_ar')
                  .inFilter('id', colorIds)
                  .timeout(const Duration(seconds: 10))
              as List;
    final makers = makerIds.isEmpty
        ? const <dynamic>[]
        : await client
                  // العمود في القاعدة اسمه `name` مش `name_ar` — الاستعلام
                  // القديم كان بيفشل وبيتبلع في الـcatch، فاسم المصنّع كان
                  // بيغيب عن النجار في أمر الإنتاج.
                  .from('manufacturers')
                  .select('id, name')
                  .inFilter('id', makerIds)
                  .timeout(const Duration(seconds: 10))
              as List;
    final colorById = {for (final c in colors) (c as Map)['id']: c};
    final makerById = {for (final m in makers) (m as Map)['id']: m};
    for (final c in choiceRows) {
      final row = Map<String, dynamic>.from(c as Map);
      final color = colorById[row['color_id']];
      final maker = makerById[row['manufacturer_id']];
      materialChoices.add({
        'color_name': color?['name_ar'],
        'color_code': color?['code'],
        'manufacturer_name': maker?['name'],
        'note': row['note'],
        'sample_requested': row['sample_requested'] == true,
      });
    }
  } catch (_) {
    // قراءة الخامات زيادة — فشلها مايوقفش أمر الإنتاج نفسه.
  }

  final catList = results[0] as List? ?? const [];
  final cat = catList.isEmpty ? null : catList.first;
  final stages = results[3] as List;
  final stageIds = [
    for (final s in stages)
      if ((s as Map)['id'] != null) (s)['id'] as String,
  ];
  final photos = stageIds.isEmpty
      ? const <Map<String, dynamic>>[]
      : [
          for (final p
              in await client
                      .from('order_stage_photos')
                      .select('id, stage_id, storage_path')
                      .inFilter('stage_id', stageIds)
                      .timeout(const Duration(seconds: 10))
                  as List)
            Map<String, dynamic>.from(p as Map),
        ];
  // الترتيب من المفاتيح مش من `position` — الـposition اتلاقى معكوس.
  final defs = [...(results[4] as List)]
    ..sort(
      (a, b) => stageRankAr(
        (a as Map)['key']?.toString(),
      ).compareTo(stageRankAr((b as Map)['key']?.toString())),
    );
  final stageNames = {for (final d in defs) (d as Map)['key']: d['name_ar']};
  final photoCountByStage = <String, int>{};
  final stagePhotos = <String, List<Map<String, dynamic>>>{};
  for (final p in photos) {
    final m = p as Map;
    final sid = m['stage_id'] as String;
    photoCountByStage[sid] = (photoCountByStage[sid] ?? 0) + 1;
    stagePhotos.putIfAbsent(sid, () => []).add({
      'id': m['id'],
      'storage_path': m['storage_path'],
    });
  }
  final stageByKey = {for (final s in stages) (s as Map)['stage_key']: s};
  final paid = (results[6] as List)
      .where((p) => (p as Map)['state'] == 'paid')
      .fold<double>(0, (s, p) => s + (numOrNull(p['amount_egp']) ?? 0));
  final meList = results[8] as List? ?? const [];
  final me = meList.isEmpty ? null : meList.first;

  // مين سجّل التسليم — الاسم من البروفايل، مش تخمين.
  String? deliveredBy;
  final deliveryRow = results[7] as Map?;
  final recordedBy = deliveryRow?['recorded_by'];
  if (recordedBy != null) {
    try {
      final who = await client
          .from('profiles')
          .select('full_name')
          .eq('id', recordedBy)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));
      deliveredBy = who?['full_name']?.toString();
    } catch (_) {
      deliveredBy = null;
    }
  }

  final profile = req['profiles'] as Map<String, dynamic>?;
  return {
    'order': req,
    'category_name': cat?['name_ar'],
    'customer_name': profile?['full_name'],
    'phone': profile?['phone'],
    'area': profile?['area'],
    'items': results[1],
    'drawings': results[2],
    'stages': stages,
    'stage_defs': defs,
    'stage_names': stageNames,
    'stage_by_key': stageByKey,
    'photo_count_by_stage': photoCountByStage,
    'stage_photos': stagePhotos,
    'contract': results[5],
    'payments': results[6],
    'paid': paid,
    'delivery': results[7],
    'material_choices': materialChoices,
    'delivered_by_name': deliveredBy,
    'me': me?['full_name'],
  };
});

/// P-11: notifications for the signed-in production user.
final productionNotificationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      ref.watch(authStateProvider);
      ref.watch(staffOrdersTickProvider);
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return const [];
      final rows = await Supabase.instance.client
          .from('notifications')
          .select('id, type, payload, read_at, created_at')
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(50)
          .timeout(const Duration(seconds: 10));
      return [
        for (final r in rows as List) Map<String, dynamic>.from(r as Map),
      ];
    });

/// يعلّم الإشعارات كمقروءة (mark_notifications_read).
Future<void> markNotificationsRead(List<int> ids) async {
  if (ids.isEmpty) return;
  await Supabase.instance.client
      .rpc<dynamic>('mark_notifications_read', params: {'p_ids': ids})
      .timeout(const Duration(seconds: 10));
}

/// حذف صورة مرحلة. الخادم بيتحقق إن اللي بيحذف موظف، وبيشيل الملف من التخزين.
Future<void> deleteStagePhoto(String photoId) async {
  await Supabase.instance.client
      .rpc<dynamic>('delete_order_stage_photo', params: {'p_photo_id': photoId})
      .timeout(const Duration(seconds: 10));
}

/// يسجّل مرحلة تنفيذ جديدة («create_order_stage») — مع صور اختيارية.
Future<void> createOrderStage({
  required String requestId,
  required String stageKey,
  required String happenedOn,
  required String noteAr,
  required List<String> storagePaths,
}) {
  return Supabase.instance.client
      .rpc(
        'create_order_stage',
        params: {
          'p_request_id': requestId,
          'p_stage_key': stageKey,
          'p_happened_on': happenedOn,
          'p_note_ar': noteAr,
          'p_storage_paths': storagePaths,
        },
      )
      .timeout(const Duration(seconds: 10));
}

/// يحدّث موعد/سبب تأخير أحدث مرحلة للطلب.
///
/// بيرجّع false لو مفيش صف اتحدّث خالص (المرحلة مش موجودة أو مفيش صلاحية
/// عليها). قبل كده النداء كان بيرجع ساكت والشاشة كانت بتقول «اتسجل» على
/// حاجة القاعدة رفضتها.
Future<bool> updateStageSchedule({
  required String stageId,
  required String expectedOn,
  required String delayReason,
}) async {
  // الكتابة بقت من دالة القاعدة (staff_set_stage_schedule): بتتحقق من
  // الصلاحية ومن وجود المرحلة، وبترجّع false لو مفيش صف اتحدّث.
  final ok = await Supabase.instance.client
      .rpc<bool>(
        'staff_set_stage_schedule',
        params: {
          'p_stage_id': stageId,
          'p_expected_on': expectedOn,
          'p_delay_reason': delayReason,
        },
      )
      .timeout(const Duration(seconds: 10));
  return ok == true;
}


/// مراحل التصنيع اللي اتسجلت من غير صور — للنجار بس، من نفس الطلبات اللي
/// شايفها (الباك-إند هو اللي بيحدد الطلبات دي).
final productionStagesWithoutPhotosProvider = FutureProvider<int>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final stages = await client
      .from('production_stages')
      .select('id')
      .timeout(const Duration(seconds: 15));
  final ids = [for (final s in stages as List) (s as Map)['id'] as String];
  if (ids.isEmpty) return 0;
  final photos = await client
      .from('order_stage_photos')
      .select('stage_id')
      .inFilter('stage_id', ids)
      .timeout(const Duration(seconds: 15));
  final withPhotos = {
    for (final p in photos as List) (p as Map)['stage_id'] as String
  };
  return ids.where((id) => !withPhotos.contains(id)).length;
});

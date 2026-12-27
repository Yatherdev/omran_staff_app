import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../staff_realtime.dart';
import '../../../core/num_parse.dart';

/// Resources data layer — the catalog: manufacturers, material_colors
/// (each colour is a sellable «خامة» with code CL-xxx), board prices.
/// Direct table writes under manage_catalog; no approval, no draft.

final resourcesCatalogProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final results = await Future.wait([
    client.from('manufacturers').select('*'),
    client.from('material_colors').select('*'),
    client.from('material_costs').select('id, color_id, purchase_price, unit, valid_from'),
    client.from('quote_items').select('color_id').not('color_id', 'is', null).limit(2000),
  ]);

  final mfrs = [for (final m in results[0] as List) Map<String, dynamic>.from(m as Map)];
  final colors = [for (final c in results[1] as List) Map<String, dynamic>.from(c as Map)];
  final costs = [for (final c in results[2] as List) Map<String, dynamic>.from(c as Map)];
  final usage = <String, int>{};
  for (final q in results[3] as List) {
    final cid = (q as Map)['color_id'] as String?;
    if (cid != null) usage[cid] = (usage[cid] ?? 0) + 1;
  }

  final costByColor = <String, Map<String, dynamic>>{};
  for (final c in costs) {
    costByColor[c['color_id'] as String] = c;
  }
  final mfrName = {for (final m in mfrs) m['id']: m['name']};
  final mfrKind = {for (final m in mfrs) m['id']: m['kind']};
  // حالة المصنّع — عشان المعاينة تعرف تعرض اللي العميل شايفه بالظبط.
  final mfrActive = {for (final m in mfrs) m['id']: m['is_active'] != false};
  final mfrStatus = {for (final m in mfrs) m['id']: m['status']};

  final materials = [
    for (final c in colors)
      {
        ...c,
        'manufacturer_name': mfrName[c['manufacturer_id']],
        'manufacturer_kind': mfrKind[c['manufacturer_id']],
        'orders': usage[c['id']] ?? 0,
        'cost': costByColor[c['id']],
        'has_price': c['board_price'] != null && c['price_unit'] != null,
        'manufacturer_active': mfrActive[c['manufacturer_id']],
        'manufacturer_status': mfrStatus[c['manufacturer_id']],
        // العمود ممكن يكون لسه مش متضاف في القاعدة، فغيابه معناه «شغّالة».
        'is_active': c['is_active'] != false,
      }
  ];
  // الشغّال الأول، وبعده الأكثر طلبًا.
  materials.sort((a, b) {
    final active = (b['is_active'] == true ? 1 : 0)
        .compareTo(a['is_active'] == true ? 1 : 0);
    if (active != 0) return active;
    return intOr(b['orders']).compareTo(intOr(a['orders']));
  });

  return {'manufacturers': mfrs, 'materials': materials};
});

/// R-02: one material (color) with manufacturer + cost.
final resourcesMaterialProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final color = await client
      .from('material_colors')
      .select('''
        id, manufacturer_id, code, name_ar, hex, thickness_mm,
        sheet_size, finish, texture, tech_specs, board_price,
        price_unit, added_at
      ''')
      .eq('id', id)
      .single().timeout(const Duration(seconds: 10));
  // المصنع بقى اختياري (وبطّلنا نستخدمه) — بنقراه بس لو موجود.
  final mfrId = color['manufacturer_id'];
  final mfr = mfrId == null
      ? null
      : await client
          .from('manufacturers')
          .select('id, name, kind, price_tier, catalog_year')
          .eq('id', mfrId)
          .maybeSingle();
  final cost = await client
      .from('material_costs')
      .select('id, purchase_price, unit, valid_from')
      .eq('color_id', id)
      .order('valid_from', ascending: false)
      .limit(1)
      .maybeSingle().timeout(const Duration(seconds: 10));
  return {
    'color': color,
    'manufacturer': mfr,
    'cost': cost,
  };
});

/// R-07: one manufacturer + its colors.
final resourcesManufacturerProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  final mfr = await client
      .from('manufacturers')
      .select('id, name, kind, price_tier, catalog_year, logo_path')
      .eq('id', id)
      .single().timeout(const Duration(seconds: 10));
  final colors = await client
      .from('material_colors')
      .select('id, code, name_ar, board_price, price_unit, thickness_mm')
      .eq('manufacturer_id', id)
      .order('code').timeout(const Duration(seconds: 10));
  return {'manufacturer': mfr, 'colors': colors};
});

/// يحفظ لون/خامة — إنشاء أو تحديث («material_colors»).
Future<void> saveMaterialColor({
  String? colorId,
  required Map<String, dynamic> data,
}) {
  // الإنشاء والتعديل من دالة القاعدة (staff_catalog_save_color): بتتحقق من
  // الصلاحية، وسجل التغييرات بيتكتب على الجدول نفسه.
  return Supabase.instance.client
      .rpc<dynamic>(
        'staff_catalog_save_color',
        params: {'p_color_id': colorId, 'p_patch': data},
      )
      .timeout(const Duration(seconds: 10));
}

/// يوقف خامة أو يرجّعها — مفيش حذف، عشان العروض القديمة تفضل مفهومة.
Future<void> setMaterialActive(String colorId, bool active) {
  return Supabase.instance.client
      .rpc<dynamic>(
        'staff_catalog_set_color_active',
        params: {'p_color_id': colorId, 'p_active': active},
      )
      .timeout(const Duration(seconds: 10));
}

/// ينشئ مصنع («manufacturers»).
Future<void> createManufacturer({
  required String name,
  required String kind,
  required int priceTier,
  required int catalogYear,
}) {
  return Supabase.instance.client
      .rpc<dynamic>('staff_catalog_save_manufacturer', params: {
        'p_id': null,
        'p_patch': {
          'name': name,
          'kind': kind,
          'price_tier': priceTier,
          'catalog_year': catalogYear,
          'status': 'approved',
        },
      })
      .timeout(const Duration(seconds: 10));
}

/// يعدّل بيانات مصنع («manufacturers»).
Future<void> updateManufacturer({
  required String id,
  required String name,
  required String kind,
  required int priceTier,
  required int catalogYear,
}) {
  return Supabase.instance.client
      .rpc<dynamic>('staff_catalog_save_manufacturer', params: {
        'p_id': id,
        'p_patch': {
          'name': name,
          'kind': kind,
          'price_tier': priceTier,
          'catalog_year': catalogYear,
        },
      })
      .timeout(const Duration(seconds: 10));
}

/// يوقف مصنع أو يرجّعه، ومعاه خاماته.
Future<void> setManufacturerActive(String manufacturerId, bool active) async {
  // دالة واحدة بتوقف المصنع وخاماته مع بعض.
  await Supabase.instance.client
      .rpc<dynamic>(
        'staff_catalog_set_manufacturer_active',
        params: {'p_id': manufacturerId, 'p_active': active},
      )
      .timeout(const Duration(seconds: 10));
}

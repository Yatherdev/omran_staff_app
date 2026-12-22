import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import 'resources_edit_screens.dart';
import 'resources_materials_screens.dart';
import 'resources_repository.dart';

import '../staff_toast.dart';
import '../../../core/num_parse.dart';
// ---------------------------------------------------------------------------
// R-06/07/08 المصنّعين
// ---------------------------------------------------------------------------

class ResourcesManufacturersScreen extends ConsumerWidget {
  const ResourcesManufacturersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = ref.watch(resourcesCatalogProvider);
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: cat,
      title: 'المصنّعين',
      loadingRows: 5,
      subtitleOf: (d) => '${(d['manufacturers'] as List).length} مصنّع',
      children: (d) {
        final mfrs = d['manufacturers'] as List;
        final materials = d['materials'] as List;
        final colorCount = <String, int>{};
        for (final m in materials) {
          final mid = (m as Map)['manufacturer_id'] as String;
          colorCount[mid] = (colorCount[mid] ?? 0) + 1;
        }
        return [
          Row(
              children: [
                Expanded(
                  child: StaffButton(
                    label: 'أضف مصنّع',
                    kind: StaffButtonKind.secondary,
                    expand: false,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const ResourcesAddManufacturerScreen()),
                    ),
                  ),
                ),
              ],
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('${mfrs.length} مصنّعين', true),
              ('${materials.length} خامة', false),
            ])),
            for (final m in mfrs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StaffCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text((m as Map)['name']?.toString() ?? '',
                        style: StaffText.of(context).tableName),
                    subtitle: Text(
                      '${manufacturerKindAr(m['kind']?.toString())} · فئة ${m['price_tier'] ?? '—'} · كتالوج ${m['catalog_year'] ?? '—'} · ${colorCount[m['id']] ?? 0} ألوان${m['is_active'] == false ? ' · موقوف' : ''}',
                      style: StaffText.of(context).cardKey,
                    ),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ResourcesManufacturerScreen(
                            manufacturerId: m['id'].toString()),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'المصنّع اللي عنده خامات مش بيتحذف · لازم تشيل خاماته الأول.',
            ),
        ];
      },
    );
  }

}

/// R-07 مصنّع · التفاصيل
class ResourcesManufacturerScreen extends ConsumerWidget {
  const ResourcesManufacturerScreen({super.key, required this.manufacturerId});
  final String manufacturerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(resourcesManufacturerProvider(manufacturerId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'المصنّع',
      loadingRows: 3,
      titleOf: (m) => (m['manufacturer'] as Map)['name']?.toString() ?? '',
      subtitleOf: (m) => '${(m['colors'] as List).length} خامة',
      onClose: staffClose(context),
      children: (m) {
        final mfr = m['manufacturer'] as Map;
        final colors = m['colors'] as List;
        return [
          StaffKeyValueCard(
              title: 'المصنّع',
              rows: [
                StaffKeyValue(label: 'الاسم', value: mfr['name']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'النوع', value: manufacturerKindAr(mfr['kind']?.toString())),
                StaffKeyValue(
                    label: 'الفئة', value: '${mfr['price_tier'] ?? '—'} من ٣'),
                StaffKeyValue(
                    label: 'سنة الكتالوج',
                    value: mfr['catalog_year']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'الحالة',
                    value: mfr['is_active'] == false
                        ? 'موقوف — مش ظاهر للعميل'
                        : 'شغّال'),
              ],
            ),
            const SizedBox(height: 12),
            StaffSectionHeader(title: 'خاماته · ${colors.length}'),
            for (final c in colors)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: StaffCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Row(
                      children: [
                        StaffLtrText((c as Map)['code']?.toString() ?? '',
                            style: StaffText.of(context).tableCode),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(c['name_ar']?.toString() ?? '',
                              style: StaffText.of(context).tableName),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      c['board_price'] != null
                          ? '${formatEgpAr(numOr(c['board_price']))} / ${c['price_unit'] ?? 'لوح'}'
                          : 'سعر اللوح ناقص',
                      style: StaffText.of(context).cardKey,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ResourcesMaterialScreen(
                            colorId: c['id'].toString()),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            const StaffNote(
              text:
                  'تعديل المصنّع بيأثر على كل خاماته في تطبيق العميل على طول.',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'أضف خامة',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ResourcesAddMaterialScreen(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'عدّل المصنّع',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ResourcesAddManufacturerScreen(
                          manufacturerId: manufacturerId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: mfr['is_active'] == false ? 'رجّع المصنّع' : 'إيقاف المصنّع',
                  kind: mfr['is_active'] == false
                      ? StaffButtonKind.secondary
                      : StaffButtonKind.destructive,
                  onPressed: () => _toggleActive(context, ref, mfr),
                ),
              ),
            ]),
        ];
      },
    );
  }

  Future<void> _toggleActive(
      BuildContext context, WidgetRef ref, Map mfr) async {
    final active = mfr['is_active'] != false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(active ? 'إيقاف المصنّع' : 'رجوع المصنّع'),
        content: Text(active
            ? 'هيتقفل ${mfr['name']} وخاماته كلها من كتالوج العميل، والعروض والطلبات القديمة تفضل زي ما هي. مفيش حذف.'
            : 'هيرجع ${mfr['name']} وخاماته تظهر للعميل تاني.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(active ? 'أوقف' : 'رجّع')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await setManufacturerActive(manufacturerId, !active);
      ref.invalidate(resourcesCatalogProvider);
      ref.invalidate(resourcesManufacturerProvider(manufacturerId));
      if (context.mounted) {
        staffToastOk(context, active ? 'المصنّع اتوقف' : 'المصنّع رجع');
      }
    } catch (e) {
      if (context.mounted) {
        staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
      }
    }
  }

}

/// R-08 إضافة مصنّع
class ResourcesAddManufacturerScreen extends ConsumerStatefulWidget {
  const ResourcesAddManufacturerScreen({super.key, this.manufacturerId});
  final String? manufacturerId;

  @override
  ConsumerState<ResourcesAddManufacturerScreen> createState() =>
      _ResourcesAddManufacturerScreenState();
}

class _ResourcesAddManufacturerScreenState
    extends ConsumerState<ResourcesAddManufacturerScreen> {
  final _name = TextEditingController();
  String _kind = 'mdf';
  int _tier = 1;
  int _year = DateTime.now().year;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.manufacturerId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final d = await ref
              .read(resourcesManufacturerProvider(widget.manufacturerId!).future);
          if (!mounted) return;
          final m = d['manufacturer'] as Map;
          _name.text = m['name']?.toString() ?? '';
          _kind = m['kind']?.toString() ?? 'mdf';
          _tier = intOrNull(m['price_tier']) ?? 1;
          _year = intOrNull(m['catalog_year']) ?? DateTime.now().year;
          setState(() {});
        } catch (e) {
          if (!mounted) return;
          staffToast(context, staffErrorMessage(e),
              kind: StaffToastKind.error);
        }
      });
    }
  }

  static const _kinds = [
    ('mdf', 'MDF'),
    ('countertop', 'كونتر'),
    ('veneer', 'قشرة'),
    ('acrylic', 'أكريليك'),
    ('marble', 'رخام'),
    ('other', 'أخرى'),
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      if (widget.manufacturerId == null) {
        await createManufacturer(
          name: _name.text.trim(),
          kind: _kind,
          priceTier: _tier,
          catalogYear: _year,
        );
      } else {
        await updateManufacturer(
          id: widget.manufacturerId!,
          name: _name.text.trim(),
          kind: _kind,
          priceTier: _tier,
          catalogYear: _year,
        );
      }
      ref.invalidate(resourcesCatalogProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cat = ref.watch(resourcesCatalogProvider);
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: cat,
      title: widget.manufacturerId == null ? 'إضافة مصنّع' : 'تعديل المصنّع',
      subtitle: 'كتالوج',
      loadingRows: 3,
      onClose: staffClose(context),
      children: (d) {
        final mfrs = d['manufacturers'] as List;
        return [
          StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('بيانات المصنّع', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(hintText: 'الاسم'),
                  ),
                  const SizedBox(height: 8),
                  Text('النوع', style: StaffText.of(context).cardKey),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final k in _kinds)
                        StaffChip(
                          label: k.$2,
                          selected: _kind == k.$1,
                          onTap: () => setState(() => _kind = k.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('الفئة', style: StaffText.of(context).cardKey),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var t = 1; t <= 3; t++)
                        StaffChip(
                          label: '$t',
                          selected: _tier == t,
                          onTap: () => setState(() => _tier = t),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('قبل ما تضيف · شوف لو موجود', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  for (final m in mfrs.take(5))
                    Text(
                      '${(m as Map)['name']} · ${manufacturerKindAr(m['kind']?.toString())}',
                      style: StaffText.of(context).cardBody,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'المصنّع نفسه مش بيظهر للعميل · اللي بيظهر خاماته وألوانه.',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: widget.manufacturerId == null
                      ? 'احفظ المصنّع'
                      : 'احفظ التعديل',
                  onPressed: _busy || _name.text.trim().isEmpty ? null : _save,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'إلغاء',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ]),
        ];
      },
    );
  }

}


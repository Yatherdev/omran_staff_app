import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import 'resources_edit_screens.dart';
import 'resources_manufacturers_screens.dart';
import 'resources_repository.dart';

import '../staff_toast.dart';
/// R-01 الخامات — catalog list sorted by usage.
class ResourcesMaterialsScreen extends ConsumerStatefulWidget {
  const ResourcesMaterialsScreen({super.key});

  @override
  ConsumerState<ResourcesMaterialsScreen> createState() =>
      _ResourcesMaterialsScreenState();
}

class _ResourcesMaterialsScreenState
    extends ConsumerState<ResourcesMaterialsScreen> {
  int _chip = 0;
  String _search = '';
  static const _chips = ['الكل', 'MDF', 'كونتر', 'رخام', 'قشرة'];

  @override
  Widget build(BuildContext context) {
    final cat = ref.watch(resourcesCatalogProvider);
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: cat,
      title: 'الخامات',
      onRetry: () => ref.invalidate(resourcesCatalogProvider),
      loadingRows: 6,
      subtitleOf: (d) =>
          '${(d['materials'] as List? ?? const []).length} خامة · ${(d['manufacturers'] as List? ?? const []).length} مصنّع',
      children: (d) {
        var list = d['materials'] as List? ?? const [];
        if (_chip > 0) {
          final kind = switch (_chips[_chip]) {
            'MDF' => 'mdf',
            'كونتر' => 'countertop',
            'رخام' => 'marble',
            'قشرة' => 'veneer',
            _ => null,
          };
          if (kind != null) {
            list = list
                .where((m) => (m as Map)['manufacturer_kind'] == kind)
                .toList();
          }
        }
        if (_search.isNotEmpty) {
          list = list
              .where((m) =>
                  (m['code']?.toString() ?? '').contains(_search) ||
                  (m['name_ar']?.toString() ?? '').contains(_search) ||
                  (m['manufacturer_name']?.toString() ?? '')
                      .contains(_search))
              .toList();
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
                const SizedBox(width: 8),
                Expanded(
                  child: StaffButton(
                    label: 'أضف خامة',
                    expand: false,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const ResourcesAddMaterialScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StaffFilterChips(
              options: _chips,
              selectedIndex: _chip,
              onSelect: (i) => setState(() => _chip = i),
            ),
            const SizedBox(height: 8),
            StaffFilterBar(
              hint: 'ابحث بالكود أو الاسم أو المصنّع',
              onChanged: (v) => setState(() => _search = v),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('${list.length} خامة', true),
              ('الأكثر طلبًا', false),
            ])),
            if (list.isEmpty)
              const StaffEmptyState(title: 'مفيش خامات في الفلتر ده')
            else
              for (final m in list)
                ResourcesMaterialTile(material: m as Map<String, dynamic>),
        ];
      },
    );
  }

}

class ResourcesMaterialTile extends StatelessWidget {
  const ResourcesMaterialTile({required this.material});
  final Map<String, dynamic> material;

  @override
  Widget build(BuildContext context) {
    final hasPrice = material['has_price'] == true;
    final price = material['board_price'];
    final unit = material['price_unit'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: StaffCard(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          title: Row(
            children: [
              StaffLtrText(material['code']?.toString() ?? '',
                  style: StaffText.of(context).tableCode),
              const SizedBox(width: 8),
              Expanded(
                child: Text(material['name_ar']?.toString() ?? '',
                    style: StaffText.of(context).tableName,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${material['manufacturer_name'] ?? ''} · ${manufacturerKindAr(material['manufacturer_kind']?.toString())} · ${material['thickness_mm'] ?? ''} مم · ${material['sheet_size'] ?? ''}',
                style: StaffText.of(context).cardKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                '${material['orders'] ?? 0} أوامر · ${hasPrice ? '${formatEgpAr((price as num?)?.toDouble())} / ${unit ?? 'لوح'}' : 'سعر اللوح ناقص'}${material['is_active'] == false ? ' · موقوفة' : ''}',
                style: StaffText.of(context).cardKey,
              ),
            ],
          ),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ResourcesMaterialScreen(
                  colorId: material['id'].toString()),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// R-02 خامة · التفاصيل
// ---------------------------------------------------------------------------

class ResourcesMaterialScreen extends ConsumerWidget {
  const ResourcesMaterialScreen({super.key, required this.colorId});
  final String colorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(resourcesMaterialProvider(colorId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'الخامة',
      loadingRows: 3,
      titleOf: (m) =>
          (m['color'] as Map?)?['name_ar']?.toString() ?? '',
      subtitleOf: (m) {
        final c = m['color'] as Map;
        final mfr = m['manufacturer'] as Map?;
        return '${c['code']} · ${mfr?['name'] ?? ''}';
      },
      onClose: staffClose(context),
      children: (m) {
        final c = m['color'] as Map;
        final mfr = m['manufacturer'] as Map?;
        final cost = m['cost'] as Map?;
        return [
          StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StaffLtrText(c['code']?.toString() ?? '',
                          style: StaffText.of(context).tableCode),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(c['name_ar']?.toString() ?? '',
                            style: StaffText.of(context).cardTitle),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${c['board_price'] != null ? formatEgpAr((c['board_price'] as num).toDouble()) : '—'} / ${c['price_unit'] ?? '—'}',
                    style: StaffText.of(context).cardBody,
                  ),
                  if (c['is_active'] == false)
                    Text('موقوفة — مش ظاهرة في كتالوج العميل',
                        style: StaffText.of(context).cardKey),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'البيانات',
              rows: [
                StaffKeyValue(
                    label: 'الاسم بالعربي', value: c['name_ar']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'المصنع', value: mfr?['name']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'النوع', value: manufacturerKindAr(mfr?['kind']?.toString())),
                StaffKeyValue(
                    label: 'السماكة والمقاس',
                    value:
                        '${c['thickness_mm'] ?? ''} مم · ${c['sheet_size'] ?? ''}'),
                StaffKeyValue(
                    label: 'سعر اللوح',
                    value: c['board_price'] != null
                        ? formatEgpAr((c['board_price'] as num).toDouble())
                        : 'ناقص'),
                StaffKeyValue(
                    label: 'وحدة البيع', value: c['price_unit']?.toString() ?? '—'),
                if (cost != null)
                  StaffKeyValue(
                      label: 'سعر الشراء',
                      value: formatEgpAr(
                          (cost['purchase_price'] as num?)?.toDouble())),
              ],
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'أي تعديل هنا — حتى سعر اللوح — بيظهر للعميل على طول. مفيش اعتماد ولا مسودة.',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'عدّل السعر',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ResourcesAddMaterialScreen(
                          colorId: colorId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: c['is_active'] == false
                      ? 'رجّعها للكتالوج'
                      : 'إيقاف الخامة',
                  kind: c['is_active'] == false
                      ? StaffButtonKind.secondary
                      : StaffButtonKind.destructive,
                  onPressed: () => _toggleActive(context, ref, c),
                ),
              ),
            ]),
        ];
      },
    );
  }

  Future<void> _toggleActive(
      BuildContext context, WidgetRef ref, Map c) async {
    final active = c['is_active'] != false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(active ? 'إيقاف الخامة' : 'رجوع الخامة'),
        content: Text(active
            ? 'هتتقفل ${c['code']} · ${c['name_ar']} من كتالوج العميل، والعروض والطلبات القديمة تفضل زي ما هي. مفيش حذف.'
            : 'هترجع ${c['code']} · ${c['name_ar']} تظهر للعميل تاني.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(active ? 'أوقف' : 'رجّع')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await setMaterialActive(colorId, !active);
      ref.invalidate(resourcesCatalogProvider);
      ref.invalidate(resourcesMaterialProvider(colorId));
      if (context.mounted) {
        staffToastOk(context, active ? 'الخامة اتوقفت' : 'الخامة رجعت');
      }
    } catch (e) {
      if (context.mounted) {
        staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
      }
    }
  }

}

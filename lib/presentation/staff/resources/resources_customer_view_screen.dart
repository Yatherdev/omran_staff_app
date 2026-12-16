import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_labels.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'resources_repository.dart';

// ---------------------------------------------------------------------------
// R-09/10 اللي العميل شايفه
// ---------------------------------------------------------------------------

class ResourcesCustomerViewScreen extends ConsumerWidget {
  const ResourcesCustomerViewScreen({super.key, this.colorId});
  final String? colorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = ref.watch(resourcesCatalogProvider);
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: cat,
      title: 'اللي العميل شايفه',
      subtitle: 'معاينة',
      loadingRows: 4,
      children: (d) {
        final materials = d['materials'] as List;
        final visible = materials.where((m) => (m as Map)['has_price'] == true).toList();
        final hidden = materials.where((m) => (m as Map)['has_price'] != true).toList();
        return [
          StaffKpiStrip(items: [
              StaffKpi(
                  label: 'ظاهر للعميل',
                  value: formatNumberAr(visible.length)),
              StaffKpi(
                  label: 'مخفي · سعر اللوح ناقص',
                  value: formatNumberAr(hidden.length),
                  detailTone: hidden.isNotEmpty
                      ? StaffKpiTone.down
                      : StaffKpiTone.neutral),
            ]),
            const SizedBox(height: 16),
            for (final m in materials)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StaffCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StaffLtrText((m as Map)['code']?.toString() ?? '',
                              style: StaffText.of(context).tableCode),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(m['name_ar']?.toString() ?? '',
                                style: StaffText.of(context).tableName),
                          ),
                          if (m['has_price'] != true)
                            const StaffStatusChip(
                                label: 'سعر ناقص', tone: StaffChipTone.amber),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'المصنع ${m['manufacturer_name'] ?? ''} · ${m['thickness_mm'] ?? ''} مم · ${m['sheet_size'] ?? ''} · ${manufacturerKindAr(m['manufacturer_kind']?.toString())} · ${m['board_price'] != null ? '${formatEgpAr((m['board_price'] as num).toDouble())} / ${m['price_unit'] ?? 'لوح'}' : '—'}',
                        style: StaffText.of(context).cardKey,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'الستة سطور ثابتة · أي خامة من غير سعر لوح أو وحدة بيع مش بتظهر للعميل خالص.',
            ),
        ];
      },
    );
  }
}

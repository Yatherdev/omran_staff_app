import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_labels.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'resources_repository.dart';
import '../../../core/num_parse.dart';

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
      title: 'الكتالوج زي ما هيظهر للعميل',
      subtitle: 'معاينة · شاشة الكتالوج في تطبيق العميل لسه بتتبني',
      loadingRows: 4,
      children: (d) {
        final all = (d['materials'] as List?) ?? const [];
        final mfrs = (d['manufacturers'] as List?) ?? const [];
        final stoppedMfrs = {
          for (final m in mfrs)
            if ((m as Map)['is_active'] == false) m['id'] as String,
        };
        // اللي العميل بيشوفه فعلاً: شغّال، ومصنّعه شغّال، وعنده سعر ووحدة.
        bool shows(Map m) =>
            m['is_active'] != false &&
            !stoppedMfrs.contains(m['manufacturer_id']) &&
            m['has_price'] == true;
        final materials = all.where((m) => shows(m as Map)).toList();
        final hidden = all.where((m) => (m as Map)['has_price'] != true).toList();
        final stopped = all
            .where((m) =>
                (m as Map)['is_active'] == false ||
                stoppedMfrs.contains(m['manufacturer_id']))
            .toList();
        return [
          StaffKpiStrip(items: [
              StaffKpi(
                  label: 'في الكتالوج',
                  value: formatNumberAr(materials.length)),
              StaffKpi(
                  label: 'سعر اللوح ناقص',
                  value: formatNumberAr(hidden.length),
                  detailTone: hidden.isNotEmpty
                      ? StaffKpiTone.down
                      : StaffKpiTone.neutral),
              StaffKpi(
                  label: 'موقوفة',
                  value: formatNumberAr(stopped.length)),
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
                        'المصنع ${m['manufacturer_name'] ?? ''} · ${m['thickness_mm'] ?? ''} مم · ${m['sheet_size'] ?? ''} · ${manufacturerKindAr(m['manufacturer_kind']?.toString())} · ${m['board_price'] != null ? '${formatEgpAr(numOr(m['board_price']))} / ${m['price_unit'] ?? 'لوح'}' : '—'}',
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
                  'ده اللي العميل بيشوفه بالظبط: الخامات الشغّالة اللي مصنّعها شغّال وعندها سعر لوح ووحدة بيع. الموقوفة واللي سعرها ناقص مش بتظهر.',
            ),
        ];
      },
    );
  }
}

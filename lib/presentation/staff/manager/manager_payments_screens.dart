import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_scaffold.dart';
import 'manager_repository.dart';

// ---------------------------------------------------------------------------
// helpers
// ---------------------------------------------------------------------------


// ---------------------------------------------------------------------------
// M-27 الدفعات · التحصيل
// ---------------------------------------------------------------------------

class ManagerPaymentsScreen extends ConsumerWidget {
  const ManagerPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pays = ref.watch(managerPaymentsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: pays,
      title: 'الدفعات · التحصيل',
      subtitle: 'كل الدفعات',
      loadingRows: 6,
      onRetry: () => ref.invalidate(managerPaymentsProvider),
      children: (list) {
        final now = DateTime.now();
        final monthStart = DateTime(now.year, now.month);
        final month = list.where((p) {
          final at = DateTime.tryParse(
              p['paid_at']?.toString() ?? p['created_at']?.toString() ?? '');
          return at != null && at.isAfter(monthStart.subtract(const Duration(days: 1)));
        }).toList();
        final collected = month
            .where((p) => p['state'] == 'paid')
            .fold<double>(0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final due = list
            .where((p) => p['state'] == 'due')
            .fold<double>(0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final review = list.where((p) => p['state'] == 'under_review').length;
        final paidCount = month.where((p) => p['state'] == 'paid').length;
        final totalDue = list.fold<double>(
            0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final ratio = totalDue > 0 ? collected / totalDue * 100 : 0.0;
        return [
            StaffKpiStrip(items: [
              StaffKpi(
                  label: 'المحصّل',
                  value: formatEgpAr(collected),
                  detail: '$paidCount دفعات'),
              StaffKpi(label: 'المستحق', value: formatEgpAr(due)),
              StaffKpi(
                  label: 'تحت المراجعة',
                  value: formatNumberAr(review),
                  detailTone: review > 0 ? StaffKpiTone.down : StaffKpiTone.neutral),
              StaffKpi(
                  label: 'نسبة التحصيل',
                  value: formatPercentAr(ratio),
                  detail: 'من الإجمالي'),
            ]),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'الدفعات'),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطلب', flex: 2),
                StaffTableColumn(header: 'الطريقة', flex: 2),
                StaffTableColumn(header: 'الحالة', flex: 2),
                StaffTableColumn(header: 'المبلغ', flex: 2),
              ],
              rows: [
                for (final p in list.take(30))
                  [
                    staffCellCode(context, p['order_number']?.toString() ?? '—'),
                    staffCellText(context, paymentMethodAr(p['method']?.toString())),
                    StaffStatusChip(
                        label: paymentStateAr(p['state']?.toString()),
                        tone: paymentTone(p['state']?.toString())),
                    staffCellAmount(context, formatEgpAr(
                        (p['amount_egp'] as num?)?.toDouble())),
                  ],
              ],
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-28 حسب الطريقة
// ---------------------------------------------------------------------------

class ManagerPaymentsByMethodScreen extends ConsumerWidget {
  const ManagerPaymentsByMethodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pays = ref.watch(managerPaymentsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: pays,
      title: 'الدفعات حسب الطريقة',
      loadingRows: 4,
      children: (list) {
        final paid = list.where((p) => p['state'] == 'paid').toList();
        final total = paid.fold<double>(
            0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final byMethod = <String, double>{};
        for (final p in paid) {
          final m = paymentMethodAr(p['method']?.toString());
          byMethod[m] = (byMethod[m] ?? 0) +
              ((p['amount_egp'] as num?)?.toDouble() ?? 0);
        }
        final reviewCount = list
            .where((p) => p['state'] == 'under_review')
            .length;
        return [
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطريقة', flex: 2),
                StaffTableColumn(header: 'المحصّل', flex: 2),
                StaffTableColumn(header: 'النسبة', flex: 1),
              ],
              rows: [
                for (final e in byMethod.entries)
                  [
                    staffCellText(context, e.key),
                    staffCellAmount(context, formatEgpAr(e.value)),
                    staffCellText(context, total > 0
                        ? formatPercentAr(e.value / total * 100)
                        : '—'),
                  ],
              ],
            ),
            const SizedBox(height: 12),
            StaffKeyValueCard(
              title: 'ملخص الطرق',
              rows: [
                StaffKeyValue(
                    label: 'إجمالي المحصّل', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'دفعات مفتوحة للمراجعة',
                    value: formatNumberAr(reviewCount)),
              ],
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

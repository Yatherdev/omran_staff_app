import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import 'employee_order_screens.dart';
import 'employee_repository.dart';

/// «الفلوس» tab — every assigned order's payment position at a glance:
/// total, collected, remaining. Tap opens the order hub.
class EmployeeMoneyScreen extends ConsumerWidget {
  const EmployeeMoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeOrdersProvider);
    return StaffAsyncScaffold<List<EmployeeOrder>>(
      value: async,
      title: 'الفلوس',
      subtitle: 'تحصيل طلباتك',
      loadingRows: 5,
      errorMessage: 'حصل خطأ في تحميل المدفوعات',
      onRetry: () => ref.invalidate(employeeOrdersProvider),
      children: (orders) {
        final withMoney =
            orders.where((o) => o.total > 0 || o.paid > 0).toList();
        if (withMoney.isEmpty) {
          return const [
            StaffEmptyState(
              title: 'مفيش مدفوعات لسه',
              message: 'أول ما طلب يتسعّر وتحصّل فلوسه هيظهر هنا.',
            ),
          ];
        }
        final collected =
            withMoney.fold<double>(0, (s, o) => s + o.paid);
        final remaining =
            withMoney.fold<double>(0, (s, o) => s + o.remaining);
        return [
          StaffKeyValueCard(
            title: 'ملخص التحصيل',
            rows: [
              StaffKeyValue(
                  label: 'اتحصّل', value: staffMoneyAr(collected)),
              StaffKeyValue(
                  label: 'لسه مطلوب', value: staffMoneyAr(remaining)),
              StaffKeyValue(
                  label: 'عدد الطلبات', value: '${withMoney.length}'),
            ],
          ),
          const SizedBox(height: 8),
          for (final o in withMoney) ...[
            StaffCard(
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        EmployeeOrderHubScreen(orderId: o.id),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${o.orderNumber} · ${o.customerName}',
                            style: StaffText.of(context).cardTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StaffStatusChip(
                          label: requestStatusAr(o.status),
                          tone: o.status == 'delivered'
                              ? StaffChipTone.green
                              : o.isLate
                                  ? StaffChipTone.red
                                  : StaffChipTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    StaffKeyValue(
                        label: 'الإجمالي', value: staffMoneyAr(o.total)),
                    StaffKeyValue(
                        label: 'اتحصّل', value: staffMoneyAr(o.paid)),
                    StaffKeyValue(
                      label: 'المتبقي',
                      value: staffMoneyAr(o.remaining),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ];
      },
    );
  }
}

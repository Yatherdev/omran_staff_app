// اتجاه ١ — أوامر الإنتاج: الورشة مرتبة بالأولوية، مش بالتاريخ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

/// إيه اللي شاشة الإنتاج بتعرضه — الكارت اللي النجار داس عليه.
enum D1ProductionOnly { all, running, needsPhotos, done }

class D1ProductionOrdersScreen extends ConsumerWidget {
  const D1ProductionOrdersScreen({
    super.key,
    this.onOpen,
    this.only = D1ProductionOnly.all,
  });

  final D1ProductionOnly only;
  final void Function(String orderId)? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(productionOrdersProvider);
    return D1Scaffold(
      appBar: StaffAppBar(
        title: switch (only) {
          D1ProductionOnly.all => 'الإنتاج',
          D1ProductionOnly.running => 'في التصنيع',
          D1ProductionOnly.needsPhotos => 'مستنية صور',
          D1ProductionOnly.done => 'خلصت',
        },
        subtitle: 'مرتب بالأولوية',
      ),
      body: orders.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(productionOrdersProvider),
        ),
        data: (all0) {
          final list = switch (only) {
            D1ProductionOnly.all => all0,
            D1ProductionOnly.running => [
                for (final o in all0)
                  if (o.status == 'in_production') o
              ],
            D1ProductionOnly.done => [
                for (final o in all0)
                  if (o.status == 'ready_for_delivery' || o.status == 'delivered') o
              ],
            D1ProductionOnly.needsPhotos => [
                for (final o in all0)
                  if (o.status != 'delivered') o
              ],
          };
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش شغل في الورشة',
              message: 'أول ما يبدأ أمر تصنيع هيظهر هنا.',
            );
          }
          final sorted = [...list]..sort((a, b) {
              if (a.isLate != b.isLate) return a.isLate ? -1 : 1;
              return b.daysLate.compareTo(a.daysLate);
            });
          final late = sorted.where((o) => o.isLate).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  D1Stat(
                    label: 'متأخر',
                    value: formatNumberAr(late),
                    tone: late > 0 ? D1StatTone.bad : D1StatTone.neutral,
                  ),
                  const SizedBox(width: 8),
                  D1Stat(label: 'في الورشة', value: formatBigCountAr(sorted.length)),
                ],
              ),
              const SizedBox(height: D1.gap),
              for (final o in sorted) ...[
                D1Card(
                  onTap: onOpen == null ? null : () => onOpen!(o.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (o.isLate)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.errorTint,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('متأخر ${formatNumberAr(o.daysLate)} يوم',
                                  style: StaffText.of(context)
                                      .s(11, FontWeight.w700, AppColors.staffBadText)),
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(o.customerName,
                                style: StaffText.of(context).s(14, FontWeight.w700, AppColors.heading),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          Text(o.orderNumber,
                              style: StaffText.of(context).s(12, FontWeight.w700, AppColors.staffQuietText),
                              textDirection: TextDirection.ltr),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.precision_manufacturing_outlined,
                              size: 14, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text('المرحلة: ${o.stageName}',
                                style: StaffText.of(context).s(12.5, FontWeight.w600, AppColors.primary)),
                          ),
                          if (o.deliveryDate.isNotEmpty)
                            Text('تسليم ${formatDateArOr(o.deliveryDate)}',
                                style: StaffText.of(context)
                                    .s(11.5, FontWeight.w400, AppColors.staffQuietText)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

// اتجاه ١ — صور الطلب للمدير: العميل بعت إيه، وكفاية ولا لأ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerOrderPhotosScreen extends ConsumerWidget {
  const D1ManagerOrderPhotosScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'صور الطلب', subtitle: 'اللي العميل بعته'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final photos = d.photos;
          if (photos.isEmpty) {
            return const D1Empty(
              title: 'مفيش صور',
              message: 'العميل مابعتش صور للطلب ده.',
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'صور', value: formatNumberAr(photos.length)),
                          const SizedBox(width: 18),
                          D1Stat(
                            label: 'الطلب',
                            value: d.order.orderNumber.isEmpty ? '—' : d.order.orderNumber,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    for (var i = 0; i < photos.length; i++) ...[
                      D1Card(
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.staffQuiet,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.image_outlined,
                                size: 20,
                                color: AppColors.staffPlaceholderIcon,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'صورة ${formatNumberAr(i + 1)}',
                                    style: StaffText.of(context)
                                        .s(13, FontWeight.w700, AppColors.heading),
                                  ),
                                  Text(
                                    photos[i].caption,
                                    style: StaffText.of(context)
                                        .s(12, FontWeight.w400, AppColors.staffQuietText),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'راجع',
                action: 'راجع الصور',
                reason: '${formatNumberAr(photos.length)} صورة من العميل',
                onPressed: () => staffToast(
                  context,
                  'بتفتح الصور',
                  kind: StaffToastKind.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

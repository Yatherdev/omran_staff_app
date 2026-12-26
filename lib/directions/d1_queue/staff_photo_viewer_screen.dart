// اتجاه ١ — عارض الصورة: صورة واحدة كبيرة + القرار عليها.
//
// القرار: «الصورة دي واضحة وكفاية، ولا محتاج من العميل صورة تانية؟»
// فالشاشة بتعرض الصورة، رقمها من الكل، وصفها، والإجراءين على طول.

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

class D1PhotoViewerScreen extends ConsumerWidget {
  const D1PhotoViewerScreen({super.key, required this.orderId, this.initialIndex = 0});

  final String orderId;
  final int initialIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الصورة', subtitle: 'واضحة ولا محتاجة غيرها؟'),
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
              message: 'العميل مابعتش صور للطلب ده لسه.',
            );
          }
          final i = initialIndex.clamp(0, photos.length - 1);
          final photo = photos[i];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    Container(
                      height: 320,
                      decoration: BoxDecoration(
                        color: AppColors.staffQuiet,
                        borderRadius: BorderRadius.circular(D1.radius),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Center(
                            child: Icon(
                              Icons.image_outlined,
                              size: 40,
                              color: AppColors.staffPlaceholderIcon,
                            ),
                          ),
                          PositionedDirectional(
                            top: 10,
                            start: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${formatNumberAr(i + 1)} من ${formatNumberAr(photos.length)}',
                                style: StaffText.of(context)
                                    .s(11, FontWeight.w600, AppColors.heading),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            photo.caption,
                            style: StaffText.of(context)
                                .s(14, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 6),
                          D1Row(
                            label: 'الطلب',
                            value: d.order.orderNumber.isEmpty
                                ? '—'
                                : d.order.orderNumber,
                          ),
                          D1Row(
                            label: 'العميل',
                            value: d.order.customerName.isEmpty
                                ? '—'
                                : d.order.customerName,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 0, D1.gutter, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => staffToast(
                          context,
                          'اتطلب من العميل صورة أوضح',
                          kind: StaffToastKind.ok,
                        ),
                        child: const Text('محتاج صورة أوضح'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => staffToast(
                          context,
                          'الصورة اتقبلت',
                          kind: StaffToastKind.ok,
                        ),
                        child: const Text('واضحة'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

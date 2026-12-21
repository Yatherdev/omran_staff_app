// اتجاه ١ — تغيير الحالة: الحالات المسموحة بس، وسبب واضح لكل واحدة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1StatusChangeScreen extends ConsumerWidget {
  const D1StatusChangeScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تغيير الحالة'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final current = d.order.status;
          final options = _nextStatuses(current);
          if (options.isEmpty) {
            return const D1Empty(
              title: 'مفيش حالة بعد كده',
              message: 'الطلب وصل لآخر مرحلة.',
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    const D1SectionTitle(title: 'هو دلوقتي', hint: 'الحالة الحالية'),
                    D1Card(child: D1Row(label: 'الحالة', value: statusLabelAr(current), strong: true)),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'اللي مسموح تعمله', hint: 'كل واحدة بسببها'),
                    for (final s in options) ...[
                      D1Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(statusLabelAr(s.$1),
                                style: StaffText.of(context).s(14, FontWeight.w700, AppColors.heading)),
                            const SizedBox(height: 2),
                            Text(s.$2,
                                style: StaffText.of(context)
                                    .s(12, FontWeight.w400, AppColors.staffQuietText)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'غيّر',
                action: 'اختار حالة من فوق',
                reason: 'الحالة بتغيّر اللي العميل شايفه',
                onPressed: () => staffToast(context, 'اتجاه تجريبي: التغيير في الشاشة الأصلية',
                    kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }

  /// الحالات المسموحة من الحالة الحالية — والقاعدة: مفيش رجوع للخلف.
  static List<(String, String)> _nextStatuses(String status) => switch (status) {
        'new' || 'submitted' => [
            ('under_review', 'بعد ما تبص على الطلب'),
          ],
        'under_review' => [
            ('quoted', 'بعد ما تبعت عرض السعر'),
            ('awaiting_customer', 'لو محتاج توضيح من العميل'),
          ],
        'quoted' => [
            ('contracted', 'لما العميل يوافق'),
            ('awaiting_customer', 'لو العميل طلب تعديل'),
          ],
        'contracted' => [
            ('in_production', 'لما الدفعة تتسجل والشغل يبدأ'),
          ],
        'in_production' => [
            ('ready_for_delivery', 'لما الشغل يخلص'),
          ],
        'ready_for_delivery' => [
            ('delivered', 'لما تسلّم فعلًا'),
          ],
        _ => const [],
      };
}

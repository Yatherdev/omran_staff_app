// اتجاه ١ — المراحل: عمودين (المسار والمرحلة الجاية) و(الطلب + إجراءات + سياسة).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1StagesScreen extends ConsumerWidget {
  const D1StagesScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'المراحل'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final steps = D1OrderScreen.stepsOf(o.status);
          final current = steps.indexWhere((s) => s.state == D1StepState.current);
          final next = current >= 0 && current < steps.length - 1 ? steps[current + 1].label : null;
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    const D1SectionTitle(title: 'مسار الطلب', hint: '٥ مراحل'),
                    D1Card(child: D1StepRail(steps: steps)),
                    const D1SectionTitle(title: 'المرحلة الحالية واللي بعدها'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'الحالية',
                            value: current >= 0 ? steps[current].label : 'غير معروفة',
                            strong: true,
                          ),
                          D1Row(label: 'اللي بعدها', value: next ?? 'آخر مرحلة'),
                          D1Row(label: 'الحالة في القاعدة', value: statusLabelAr(o.status)),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'اللي بيحصل في كل مرحلة'),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final s in const [
                            ('في الورشة', 'الخامات وصلت والشغل بدأ'),
                            ('تصنيع', 'التقطيع والتجميع'),
                            ('تشطيب', 'الدهان والتشطيب النهائي'),
                            ('تجميع', 'تركيب القطع مع بعض'),
                            ('تسليم', 'العميل استلم'),
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 78,
                                    child: Text(s.$1,
                                        style: StaffText.of(context)
                                            .s(12.5, FontWeight.w700, AppColors.heading)),
                                  ),
                                  Expanded(
                                    child: Text(s.$2,
                                        style: StaffText.of(context)
                                            .s(12, FontWeight.w400, AppColors.staffQuietText)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    D1OrderContext(
                      total: o.total,
                      paid: o.paid,
                      status: statusLabelAr(o.status),
                      customerName: o.customerName,
                      actions: [
                        ('سجّل المرحلة', Icons.playlist_add_check, () => staffToast(context,
                            'اتجاه تجريبي', kind: StaffToastKind.info)),
                        ('بلّغ الإنتاج', Icons.precision_manufacturing_outlined,
                            () => staffToast(context, 'اتجاه تجريبي', kind: StaffToastKind.info)),
                        ('شوف الوحدات', Icons.inventory_2_outlined, () => staffToast(context,
                            'اتجاه تجريبي', kind: StaffToastKind.info)),
                      ],
                      note: 'لما تسجل مرحلة، العميل بيشوف التحديث في تطبيقه — من غير مكالمة.',
                    ),
                  ],
                ),
              ),
              D1NextAction(
                action: next == null ? 'الطلب خلص' : 'سجّل مرحلة «$next»',
                reason: next == null ? 'مفيش مرحلة بعد كده' : 'لما تسجلها العميل بيشوف التحديث',
                onPressed: next == null
                    ? null
                    : () => staffToast(context, 'اتجاه تجريبي: تسجيل المرحلة في الشاشة الأصلية',
                        kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

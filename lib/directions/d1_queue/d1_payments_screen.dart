// اتجاه ١ — المدفوعات: الأرقام محسوبة، ومفيش حساب في الدماغ.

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

class D1PaymentsScreen extends ConsumerWidget {
  const D1PaymentsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الفلوس'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final deposit = o.total * 0.4;
          final remaining = o.total - o.paid;
          final depositMissing = deposit - o.paid;
          final next = o.total <= 0
              ? 'سعّر الطلب الأول'
              : (o.paid <= 0
                  ? 'سجّل دفعة التعاقد (٤٠٪)'
                  : (remaining > 0 ? 'تابع التحصيل' : 'خلص — مفيش متبقي'));
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    Row(
                      children: [
                        D1Stat(
                          label: 'المدفوع',
                          value: formatEgpAr(o.paid),
                          tone: o.paid > 0 ? D1StatTone.good : D1StatTone.neutral,
                        ),
                        const SizedBox(width: 8),
                        D1Stat(
                          label: 'الناقص',
                          value: remaining > 0 ? formatEgpAr(remaining) : 'خلص',
                          tone: remaining > 0 ? D1StatTone.bad : D1StatTone.good,
                        ),
                      ],
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'تفصيل الدفعة', hint: 'مقدم ٤٠٪'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'إجمالي الطلب', value: formatEgpAr(o.total), strong: true),
                          D1Row(label: 'المقدم المطلوب (٤٠٪)', value: formatEgpAr(deposit)),
                          D1Row(
                            label: 'ناقص من المقدم',
                            value: depositMissing > 0 ? formatEgpAr(depositMissing) : 'مكمّل',
                          ),
                          D1Row(label: 'المتبقي عند التسليم', value: formatEgpAr(remaining)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    D1Card(
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 16, color: AppColors.staffLabel),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'مراجعة إثبات التحويل بتحصل عند المدير، وبعدها الطلب بيتعلّم مدفوع.',
                              style: StaffText.of(context)
                                  .s(12, FontWeight.w400, AppColors.staffQuietText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                action: next,
                reason: remaining > 0
                    ? 'عشان الطلب يتحرك لازم الدفعة تتسجل'
                    : 'الفلوس مكملة',
                onPressed: () => staffToast(context, 'اتجاه تجريبي: تسجيل الدفعة في الشاشة الأصلية',
                    kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

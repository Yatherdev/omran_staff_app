// اتجاه ١ — العقد: عمودين على التابلت (نواقص + بيانات) و(فلوس + شروط + إجراءات).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_money_rules.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ContractScreen extends ConsumerWidget {
  const D1ContractScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'العقد'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final split = paymentSplitFor(null);
          final missing = <String>[
            if (o.total <= 0) 'السعر لسه مش متسجل',
            if ((d.warrantyMonths ?? 0) == 0) 'الضمان مش متحدد',
            if (d.widthCm == null && d.depthCm == null) 'المقاسات ناقصة',
          ];
          final ready = missing.isEmpty;
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ready ? 'العقد جاهز للإرسال' : 'العقد فيه نواقص',
                            style: StaffText.of(context).s(15, FontWeight.w700,
                                ready ? AppColors.staffOkText : AppColors.staffBadText),
                          ),
                          const SizedBox(height: 6),
                          if (ready)
                            Text('كل البيانات اللي العميل هيوقع عليها موجودة.',
                                style: StaffText.of(context)
                                    .s(12.5, FontWeight.w400, AppColors.staffLabel))
                          else
                            for (final m in missing)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('• $m',
                                    style: StaffText.of(context)
                                        .s(12.5, FontWeight.w400, AppColors.staffLabel)),
                              ),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'اللي هيوقع عليه العميل'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'العميل', value: o.customerName),
                          D1Row(label: 'رقم الطلب', value: o.orderNumber, ltr: true),
                          D1Row(label: 'المكان', value: o.areaText),
                          D1Row(label: 'الضمان',
                              value: (d.warrantyMonths ?? 0) == 0
                                  ? 'مش متحدد'
                                  : '${formatNumberAr(d.warrantyMonths!)} شهر'),
                          D1Row(label: 'الحالة',
                              value: d.contractSigned ? 'متوقّع' : 'لسه مااتوقّعش'),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    const D1SectionTitle(title: 'الفلوس', hint: 'ملخص'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'الإجمالي', value: formatEgpAr(o.total), strong: true),
                          // النسب الحقيقية (٤٠ / ٣٠ / ٣٠) بدل ٤٠/٦٠ المحفوظة هنا.
                          D1Row(
                              label: 'المقدم ${split.first}٪',
                              value: formatEgpAr(o.total * split.first / 100)),
                          D1Row(
                              label: 'أثناء التنفيذ ${split.making}٪',
                              value: formatEgpAr(o.total * split.making / 100)),
                          D1Row(
                              label: 'عند التسليم ${split.delivery}٪',
                              value: formatEgpAr(o.total * split.delivery / 100)),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'إجراءات سريعة'),
                    D1QuickActions(actions: [
                      ('شوف عرض السعر', Icons.receipt_long, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                      ('بيانات الوحدة', Icons.straighten, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                      ('كلّم العميل', Icons.chat_bubble_outline, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                    ]),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.staffCard,
                  border: Border(top: BorderSide(color: AppColors.staffBorder)),
                ),
                padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          ready ? 'الخطوة الجاية: إصدار العقد' : 'كمّل الناقص الأول',
                          style: StaffText.of(context)
                              .s(13, FontWeight.w600, AppColors.heading),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 150,
                        child: ready
                            ? D1RunButton(
                                label: 'أصدر العقد',
                                done: 'العقد اتصدر',
                                run: () async {
                                  await staffIssueOrderContract(orderId);
                                  ref.invalidate(employeeOrderDetailProvider(orderId));
                                },
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

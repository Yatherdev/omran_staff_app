// اتجاه ١ — العقد: عمودين على التابلت (نواقص + بيانات) و(فلوس + شروط + إجراءات).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_flow_screens.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_permissions.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ContractScreen extends ConsumerWidget {
  const D1ContractScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // العقود للخبير والإدارة والمالك بس — غير كده الشاشة مقفولة.
    if (!canViewContracts(ref)) {
      return const D1Scaffold(
        appBar: StaffAppBar(title: 'العقد'),
        body: D1Empty(
          title: 'العقد مش متاح لدورك',
          message: 'العقد بيتفتح للخبير والإدارة والمالك بس.',
        ),
      );
    }
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    // إثبات الدفع اللي على المقدم: قبل كده كان بيتوه — الشاشة دي هي شاشة
    // الطلب في الحالة «مستني عقد»، ومفيش منها طريق لشاشة الفلوس، فالإثبات
    // كان بيفضل «مستني مراجعة» ومحدش بيشوفه، والعقد مايتصدرش.
    final flow = ref.watch(orderFlowProvider(orderId)).valueOrNull;
    final pendingProofs = [
      for (final p in flow?.proofs ?? const <Map<String, dynamic>>[])
        if ('${p['state']}' == 'under_review') p,
    ];
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'العقد'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          // البوابة هي اللي السيرفر بيطلبه فعلًا: عرض مقبول بس. العقد
          // بقى بيصدر قبل دفع المقدم (قرار المالك ٢٧ ديسمبر ٢٠٢٦)، والمقدم
          // بيتسجل في العقد من خطة العرض. بوابتين الفلوس اتنقلوا مكانهم
          // الحقيقي: التصنيع بعد المقدم، والتسليم بعد دفعة التصنيع.
          final missing = <String>[
            if (o.total <= 0) 'السعر لسه مش متسجل',
            if (!d.quoteAccepted) 'العرض لسه مااتقبلش من العميل',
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
                    if (pendingProofs.isNotEmpty) ...[
                      const D1SectionTitle(
                          title: 'إثبات الدفع المستني',
                          hint: 'بيتحسم هنا — مش محتاج تسيب الطلب'),
                      for (final pr in pendingProofs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: D1Card(
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => EmployeeProofReviewScreen(
                                    orderId: orderId,
                                    proof: pr,
                                  ),
                                ),
                              );
                              ref.invalidate(orderFlowProvider(orderId));
                              ref.invalidate(
                                  employeeOrderDetailProvider(orderId));
                            },
                            child: Row(
                              children: [
                                const Icon(Icons.receipt_long_outlined,
                                    size: 18, color: AppColors.accent),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('راجع إثبات الدفع',
                                          style: StaffText.of(context).s(
                                              13.5,
                                              FontWeight.w700,
                                              AppColors.heading)),
                                      Text(
                                        '${pr['reference'] ?? ''}'.trim().isEmpty
                                            ? 'من غير رقم عملية'
                                            : 'رقم العملية: ${pr['reference']}',
                                        style: StaffText.of(context).s(11.5,
                                            FontWeight.w400,
                                            AppColors.staffQuietText),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_left,
                                    size: 18,
                                    color: AppColors.staffQuietText),
                              ],
                            ),
                          ),
                        ),
                    ],
                    const D1SectionTitle(title: 'اللي هيوقع عليه العميل'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'العميل', value: o.customerName),
                          D1Row(label: 'رقم الطلب', value: o.orderNumber, ltr: true),
                          D1Row(label: 'المكان', value: o.areaText),
                          D1Row(
                              label: 'الضمان',
                              value: (d.warrantyMonths ?? 0) == 0
                                  ? 'هيتحدد من العرض أو الإعدادات'
                                  : '${formatNumberAr(d.warrantyMonths!)} شهر'),
                          D1Row(label: 'الحالة',
                              value: d.contractSigned ? 'متوقّع' : 'لسه مااتوقّعش'),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    const D1SectionTitle(title: 'الفلوس', hint: 'نسب الدفعات من العرض'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                              label: 'الإجمالي',
                              value: formatEgpAr(o.total),
                              strong: true),
                          // النسب والمبالغ من نسخة العرض نفسها — مفيش نسب
                          // مكتوبة في الشاشة، ولو العرض مش محددها بنقولها.
                          if (d.paySplit.isEmpty)
                            D1Row(label: 'الدفعات', value: 'مش متحددة في العرض')
                          else
                            for (final p in d.paySplit)
                              D1Row(
                                label: p.$2 == null
                                    ? p.$1
                                    : '${p.$1} ${formatNumberAr(p.$2)}٪',
                                value: p.$3 == null
                                    ? 'مش متحدد'
                                    : formatEgpAr(p.$3),
                              ),
                        ],
                      ),
                    ),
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

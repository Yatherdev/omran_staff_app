// اتجاه ١ — التسليم: قايمة تحقق قبل التسليم + قرار الرصيد الناقص.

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

class D1DeliveryScreen extends ConsumerWidget {
  const D1DeliveryScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    final units = ref.watch(employeeOrderUnitsProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'التسليم'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final remaining = o.total - o.paid;
          final unitCount = units.valueOrNull?.units.length ?? 0;
          final checks = <(String, bool)>[
            ('العقد متوقّع', d.contractSigned),
            ('الوحدات مسجلة', unitCount > 0),
            ('الضمان متحدد', (d.warrantyMonths ?? 0) > 0),
            ('الرصيد مكمّل', remaining <= 0),
          ];
          final blockers = checks.where((c) => !c.$2).length;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    const D1SectionTitle(title: 'قبل ما تسلّم', hint: '٤ شروط'),
                    D1Card(
                      child: Column(
                        children: [
                          for (final c in checks)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    c.$2 ? Icons.check_circle : Icons.radio_button_unchecked,
                                    size: 16,
                                    color: c.$2 ? AppColors.staffOkText : AppColors.staffLabel,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(c.$1,
                                        style: StaffText.of(context).s(13, FontWeight.w400,
                                            AppColors.heading)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الفلوس وقت التسليم'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'المدفوع', value: formatEgpAr(o.paid)),
                          D1Row(
                            label: 'الناقص',
                            value: remaining > 0 ? formatEgpAr(remaining) : 'خلص',
                            strong: true,
                          ),
                        ],
                      ),
                    ),
                    if (remaining > 0) ...[
                      const SizedBox(height: D1.gap),
                      D1Card(
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_outlined,
                                size: 16, color: AppColors.staffBadText),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'تسليم برصيد ناقص محتاج مراجعة المدير الأول، وبعدها قرارك إنت.',
                                style: StaffText.of(context)
                                    .s(12, FontWeight.w400, AppColors.staffLabel),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'سجّل التسليم',
                action: blockers == 0
                    ? 'سجّل التسليم'
                    : (remaining > 0 ? 'اطلب مراجعة المدير للرصيد' : 'كمّل الشروط الناقصة'),
                reason: blockers == 0
                    ? 'كل الشروط تمام — سجّل التاريخ والضمان'
                    : '$blockers شرط لسه مش مكتمل',
                onPressed: () => staffToast(context, 'اتجاه تجريبي: التسجيل في الشاشة الأصلية',
                    kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

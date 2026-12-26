// اتجاه ١ — الفلوس: كام دخل، وكام لسه على العملاء.
//
// القرار: «أحصّل من مين، وكام؟» — فالشاشة بتعرض المتبقي على كل طلب
// بالأولوية، مش قايمة أرقام محتاجة حسب في الدماغ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_payments_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1EmployeeMoneyScreen extends ConsumerWidget {
  const D1EmployeeMoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeOrdersProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الفلوس', subtitle: 'المتحصل والمتبقي'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrdersProvider),
        ),
        data: (orders) {
          // الطلبات اللي خلصت (اتسلمت/اتقفلت/اتلغت/اترفضت) مابتدخلش قايمة
          // التحصيل — الباقي عليها بيتسجل في تاريخها مش في شغل مفتوح.
          final open = orders.where((o) => !d1OrderIsDone(o.status)).toList();
          final withMoney = open.where((o) => o.total > 0).toList();
          final due = withMoney.where((o) => o.remaining > 0).toList()
            ..sort((a, b) => b.remaining.compareTo(a.remaining));
          final collected = withMoney.fold<double>(0, (s, o) => s + o.paid);
          final remaining = due.fold<double>(0, (s, o) => s + o.remaining);

          if (withMoney.isEmpty) {
            return const D1Empty(
              title: 'مفيش فلوس متسجلة',
              message: 'لسه مفيش طلب عليه مبلغ.',
            );
          }

          return Column(
            children: [
              Expanded(
                // الصفوف بتتبني وقت ما تظهر، مش كلها مع كل إعادة رسم.
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  itemCount: 3 + (due.isEmpty ? 1 : due.length),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      // التلات أرقام بتتقسم على العرض بالتساوي: المبالغ
                      // الطويلة كانت بتطلع بره الكارت بكسر بيكسل على موبايل ٣٩٠.
                      return D1Card(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: D1Stat(
                                  label: 'اتحصّل', value: formatEgpAr(collected)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: D1Stat(
                                  label: 'متبقي', value: formatEgpAr(remaining)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: D1Stat(
                                  label: 'طلبات عليها فلوس',
                                  value: formatBigCountAr(due.length)),
                            ),
                          ],
                        ),
                      );
                    }
                    if (index == 1) return const SizedBox(height: D1.gap);
                    if (index == 2) {
                      return const D1SectionTitle(
                          title: 'مستني تحصيل', hint: 'الأكبر الأول');
                    }
                    if (due.isEmpty) {
                      return const D1Empty(
                        title: 'كله متحصّل',
                        message: 'مفيش مبالغ متبقية على أي طلب.',
                      );
                    }
                    final o = due[index - 3];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: D1RowCard(
                        title: o.orderNumber.isEmpty ? 'طلب' : o.orderNumber,
                        subtitle: o.customerName,
                        money: 'مدفوع ${formatEgpAr(o.paid)} من ${formatEgpAr(o.total)}',
                        status: d1StatusAr(o.status),
                        amount: formatEgpAr(o.remaining),
                        flag: o.isLate ? 'متأخر' : '',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => D1PaymentsScreen(orderId: o.id),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              D1NextAction(
                cta: 'تابع',
                action: 'تابع التحصيل',
                reason: due.isEmpty
                    ? 'مفيش مبالغ متبقية'
                    : 'على ${formatNumberAr(due.length)} طلب',
                money: due.isEmpty ? '' : formatEgpAr(remaining),
                onPressed: due.isEmpty
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                D1PaymentsScreen(orderId: due.first.id),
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

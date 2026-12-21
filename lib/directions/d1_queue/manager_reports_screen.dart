// اتجاه ١ — التقارير: التحصيل والإيراد من صفوف الدفعات نفسها.
//
// managerReportPaymentsProvider بترجّع أعمدة الدفعة بس
// (amount_egp, state, method, paid_at, created_at) — مفيش order_number ولا
// customer_name. الشاشة القديمة كانت بتقرا order_number/title/name فكان كل
// صف بيطلع «—». هنا بنعرض اللي موجود فعلًا: الإجمالي، التوزيع بالمحفظة،
// وآخر الدفعات بتاريخها وطريقتها.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_money_totals.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerReportsScreen extends ConsumerWidget {
  const D1ManagerReportsScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerReportPaymentsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'التقارير', subtitle: 'التحصيل والإيراد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerReportPaymentsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش بيانات', message: 'لسه مفيش دفعات متسجلة.');
          }
          final paid = d1SumOf(list, d1PaidStates);
          final byMethod = d1ByMethod(list, d1MethodAr);
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  Expanded(child: D1Stat(label: 'اتحصّل', value: formatEgpAr(paid))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: D1Stat(
                          label: 'عدد الدفعات', value: formatNumberAr(list.length))),
                ],
              ),
              const SizedBox(height: D1.gap),
              const D1SectionTitle(title: 'الفلوس جت إزاي', hint: 'المحصّل بس'),
              D1Card(
                child: Column(
                  children: [
                    for (final e in byMethod.entries)
                      D1Row(
                        label: e.key,
                        value: formatEgpAr(e.value),
                        strong: true,
                      ),
                    if (byMethod.isEmpty)
                      const D1Row(label: 'لسه مفيش محصّل', value: '—'),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              const D1SectionTitle(title: 'آخر الدفعات', hint: 'بالتاريخ والطريقة'),
              for (final r in list.take(20)) ...[
                D1RowCard(
                  title: d1MethodAr('${r['method'] ?? ''}'),
                  subtitle: formatDateAr('${r['paid_at'] ?? r['created_at'] ?? ''}'),
                  status: d1StatusAr('${r['state'] ?? ''}'),
                  amount: formatEgpAr(d1AmountOf(r)),
                  onTap: () => staffToast(context, 'اتجاه تجريبي: التفاصيل في الشاشة الأصلية',
                      kind: StaffToastKind.info),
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

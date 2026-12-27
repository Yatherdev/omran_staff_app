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
import '../../../core/num_parse.dart';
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
    final data = ref.watch(managerReportSummaryProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'التقارير', subtitle: 'التحصيل والإيراد'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerReportSummaryProvider),
        ),
        data: (summary) {
          final rowsTotal = (summary['rows_total'] as num?)?.toInt() ?? 0;
          if (rowsTotal == 0) {
            return const D1Empty(title: 'مفيش بيانات', message: 'لسه مفيش دفعات متسجلة.');
          }
          // الأرقام جاية محسوبة من القاعدة على كل الصفوف.
          final paid = (summary['paid_total'] as num?)?.toDouble() ?? 0;
          final byMethod = <String, double>{};
          final rawByMethod = summary['by_method'];
          if (rawByMethod is Map) {
            for (final e in rawByMethod.entries) {
              final label = d1MethodAr('${e.key}');
              final key = label.isEmpty || label == '—' ? 'غير محدد' : label;
              byMethod[key] = (byMethod[key] ?? 0) + (numOrNull(e.value) ?? 0);
            }
          }
          final recent = [
            for (final r in (summary['recent'] as List? ?? const []))
              Map<String, dynamic>.from(r as Map),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  Expanded(child: D1Stat(label: 'اتحصّل', value: formatEgpAr(paid))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: D1Stat(
                          label: 'عدد الدفعات', value: formatNumberAr(rowsTotal))),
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
              for (final r in recent) ...[
                D1RowCard(
                  title: d1MethodAr('${r['method'] ?? ''}'),
                  subtitle: formatDateAr('${r['paid_at'] ?? r['created_at'] ?? ''}'),
                  status: d1StatusAr('${r['state'] ?? ''}'),
                  amount: formatEgpAr(d1AmountOf(r)),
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

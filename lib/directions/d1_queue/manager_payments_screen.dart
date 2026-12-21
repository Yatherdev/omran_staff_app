// اتجاه ١ — الفلوس: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_money_totals.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerPaymentsScreen extends ConsumerWidget {
  const D1ManagerPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerPaymentsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الفلوس', subtitle: 'التحصيل والدفعات'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerPaymentsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'التحصيل بيتحدث لما الإثبات يتراجع.',
            );
          }
          final paid = d1SumOf(list, d1PaidStates);
          final review = d1SumOf(list, d1ReviewStates);
          final rejected = d1SumOf(list, d1RejectedStates);
          final due = d1SumOf(list, d1DueStates);
          final byMethod = d1ByMethod(list, d1MethodAr);
          final broken = d1MoneyInvariant(list, byMethod);
          assert(broken == null, broken ?? '');

          // على التابلت عمودين: الصفوف يمين والملخص شمال.
          return LayoutBuilder(
            builder: (context, box) {
              final rows = <Widget>[
                for (final row in list.take(30)) ...[
                  D1RowCard(
                    title: '${row['order_number'] ?? '—'}',
                    subtitle: [
                      '${row['customer_name'] ?? ''}',
                      _kindAr('${row['kind'] ?? ''}'),
                      d1MethodAr('${row['method'] ?? ''}'),
                      formatDateArShort('${row['paid_at'] ?? row['created_at'] ?? ''}'),
                    ].where((x) => x.isNotEmpty && x != '—').join(' · '),
                    status: d1StatusAr('${row['state'] ?? ''}'),
                    amount: _money(row),
                    flag: '${row['state'] ?? ''}' == 'rejected' ? 'مرفوض' : '',
                    onTap: () => staffToast(
                        context, 'بتفتح دفعة ${row['order_number'] ?? ''}',
                        kind: StaffToastKind.info),
                  ),
                  const SizedBox(height: 8),
                ],
              ];

              // عدّاد لكل حالة، ومجموعهم = مجموع الصفوف. «مستحق» بيظهر بس لو فيه
              // فلوس مستحقة فعلًا — مفيش عدّاد بصفر.
              final statItems = <(String, double, D1StatTone)>[
                ('اتحصّل', paid, D1StatTone.good),
                ('مستني مراجعة', review, D1StatTone.neutral),
                ('مرفوض', rejected, D1StatTone.bad),
                if (due > 0) ('مستحق', due, D1StatTone.neutral),
              ];
              // على الموبايل العدادات بتتقسم اتنين في السطر عشان الرقم مايتقطعش.
              final perRow = box.maxWidth >= 560 ? statItems.length : 2;
              final stats = Column(
                children: [
                  for (var i = 0; i < statItems.length; i += perRow) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var j = i; j < i + perRow; j++) ...[
                          if (j > i) const SizedBox(width: 8),
                          Expanded(
                            child: j < statItems.length
                                ? D1Stat(
                                    label: statItems[j].$1,
                                    value: formatEgpAr(statItems[j].$2),
                                    tone: statItems[j].$3,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              );

              final distribution = <Widget>[
                const D1SectionTitle(
                    title: 'توزيع التحصيل', hint: 'الفلوس جت إزاي'),
                D1Card(
                  child: Column(
                    children: [
                      for (final e in byMethod.entries)
                        D1Row(label: e.key, value: formatEgpAr(e.value)),
                    ],
                  ),
                ),
              ];

              // كل صف بيتحسب في عدّاد واحد، فالبوكس ده بيظهر بس لما يكون فيه
              // دفعة فعلًا محتاجة إجراء.
              final pending = <Widget>[
                if (review > 0 || rejected > 0) ...[
                  const D1SectionTitle(
                      title: 'اللي محتاج إجراء', hint: 'قبل ما يتحصّل'),
                  D1Card(
                    child: Column(
                      children: [
                        if (review > 0) ...[
                          D1Row(
                            label: 'دفعات مستنية مراجعة',
                            value: formatNumberAr(
                              list
                                  .where((r) => d1ReviewStates
                                      .contains('${r['state'] ?? ''}'))
                                  .length,
                            ),
                          ),
                          D1Row(
                            label: 'قيمتها',
                            value: formatEgpAr(review),
                            strong: true,
                          ),
                        ],
                        if (review > 0 && rejected > 0)
                          const Divider(height: 18),
                        if (rejected > 0)
                          D1Row(
                            label: 'دفعات مرفوضة',
                            value: formatEgpAr(rejected),
                            strong: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ];

              final listSection = <Widget>[
                const D1SectionTitle(title: 'آخر الدفعات', hint: 'كل الدفعات'),
                ...rows,
              ];

              // عمود واحد زي ما هو — الترتيب هو اللي بيتغير عشان العنوان يبقى
              // فوق اللي بيوصفه فعلًا.
              return ListView(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                children: [
                  stats,
                  const SizedBox(height: D1.gap),
                  ...distribution,
                  ...pending,
                  ...listSection,
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// مقدم ولا باقي — الفرق بيفرق في قرار التحصيل.
  static String _kindAr(String kind) => switch (kind) {
        'deposit' => 'مقدم',
        'final' || 'balance' => 'باقي',
        'installment' => 'قسط',
        _ => '',
      };

  static String _money(Map<String, dynamic> row) {
    final v = d1AmountOf(row);
    return v > 0 ? formatEgpAr(v) : '—';
  }
}

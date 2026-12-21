// اتجاه ١ — الفلوس: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerPaymentsScreen extends ConsumerWidget {
  const D1ManagerPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerPaymentsProvider);
    return StaffScaffold(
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
          // على التابلت عمودين: الصفوف يمين والتوزيع شمال — الفراغ يبقى داتا.
          return LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 905;
              final rows = <Widget>[
                for (final row in list.take(30)) ...[
                  D1RowCard(
                    title: '${row['order_number'] ?? '—'}',
                    subtitle: [
                      '${row['customer_name'] ?? ''}',
                      _kindAr('${row['kind'] ?? ''}'),
                      d1MethodAr('${row['method'] ?? ''}'),
                      formatDateAr('${row['paid_at'] ?? row['created_at'] ?? ''}'),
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
              final stats = Row(
                children: [
                  Expanded(
                    child: D1Stat(
                      label: 'اتحصّل',
                      value: formatEgpAr(_sum(list, const ['paid'])),
                      tone: D1StatTone.good,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: D1Stat(
                      label: 'مستني مراجعة',
                      value: formatEgpAr(_sum(list, const ['pending_review', 'pending'])),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: D1Stat(
                      label: 'مرفوض',
                      value: formatEgpAr(_sum(list, const ['rejected'])),
                      tone: D1StatTone.bad,
                    ),
                  ),
                ],
              );
              final summary = <Widget>[
                const D1SectionTitle(title: 'التوزيع', hint: 'فلوس بإيه'),
                D1Card(
                  child: Column(
                    children: [
                      for (final e in _byMethod(list).entries)
                        D1Row(label: e.key, value: formatEgpAr(e.value)),
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
                const D1SectionTitle(title: 'اللي محتاج إجراء', hint: 'قبل ما تتحصّل'),
                D1Card(
                  child: Column(
                    children: [
                      if (_sum(list, const ['pending_review', 'pending']) > 0) ...[
                        D1Row(
                          label: 'دفعات مستنية مراجعة',
                          value: formatNumberAr(
                            list.where((r) =>
                                const ['pending_review', 'pending']
                                    .contains('${r['state'] ?? ''}')).length,
                          ),
                        ),
                        D1Row(
                          label: 'قيمتها',
                          value: formatEgpAr(
                              _sum(list, const ['pending_review', 'pending'])),
                          strong: true,
                        ),
                      ],
                      if (_sum(list, const ['rejected']) > 0)
                        D1Row(
                          label: 'دفعات مرفوضة',
                          value: formatEgpAr(_sum(list, const ['rejected'])),
                          strong: true,
                        ),
                      if (_sum(list, const ['pending_review', 'pending']) == 0 &&
                          _sum(list, const ['rejected']) == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            'كل الدفعات اتحصّلت — مفيش حاجة مستنية.',
                            style: StaffText.of(context)
                                .s(12.5, FontWeight.w400, AppColors.staffQuietText),
                          ),
                        ),
                    ],
                  ),
                ),
              ];

              if (!wide) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [stats, const SizedBox(height: D1.gap), ...summary, ...rows],
                );
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                child: Column(
                  children: [
                    stats,
                    const SizedBox(height: D1.gap),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: ListView(children: rows)),
                          const SizedBox(width: 12),
                          Expanded(flex: 2, child: ListView(children: summary)),
                        ],
                      ),
                    ),
                  ],
                ),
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

  /// مجموع المدفوع لكل طريقة دفع — عشان المدير يعرف الفلوس جاية إزاي.
  static Map<String, double> _byMethod(List<Map<String, dynamic>> rows) {
    final out = <String, double>{};
    for (final r in rows) {
      if ('${r['state'] ?? ''}' != 'paid') continue;
      final method = d1MethodAr('${r['method'] ?? ''}');
      final amount = ((r['amount_egp'] as num?) ?? 0).toDouble();
      out[method.isEmpty ? 'غير محدد' : method] =
          (out[method.isEmpty ? 'غير محدد' : method] ?? 0) + amount;
    }
    return out;
  }

  static double _sum(List<Map<String, dynamic>> rows, List<String> states) {
    var total = 0.0;
    for (final r in rows) {
      if (!states.contains('${r['state'] ?? ''}')) continue;
      total += ((r['amount_egp'] as num?) ?? 0).toDouble();
    }
    return total;
  }

  static String _money(Map<String, dynamic> row) {
    final pay = row['payment'];
    final v = row['total'] ??
        row['total_egp'] ??
        row['amount_egp'] ??
        row['amount'] ??
        row['paid_egp'] ??
        row['price'] ??
        (pay is Map ? pay['amount_egp'] : null);
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

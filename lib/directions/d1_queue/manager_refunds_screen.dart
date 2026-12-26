// اتجاه ١ — الاسترداد: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../core/num_parse.dart';

class D1ManagerRefundsScreen extends ConsumerWidget {
  const D1ManagerRefundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerRefundsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الاسترداد', subtitle: 'المبالغ اللي راجعة للعملاء'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerRefundsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'الاسترداد للمدير بس.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'استردادات', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'الإجمالي',
                      value: formatEgpAr(
                        list.fold<double>(
                          0,
                          (s, r) => s + (numOr(r['amount_egp'])),
                        ),
                      ),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['order_number'] ?? '—'}',
                  subtitle: [
                    '${row['customer_name'] ?? ''}',
                    if ('${row['reason'] ?? ''}'.isNotEmpty) '${row['reason']}',
                    formatDateArOr('${row['created_at'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${row['status'] ?? row['state'] ?? ''}'),
                  amount: _money(row),
                  // الاسترداد مربوط بدفعة، والدفعة هي اللي مربوطة بالطلب.
                  onTap: () => d1OpenOrder(
                      context, '${row['request_id'] ?? row['payment_request_id'] ?? ''}'),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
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

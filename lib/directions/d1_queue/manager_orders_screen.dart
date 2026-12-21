// اتجاه ١ — الطلبات: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_order_detail_screen.dart';

class D1ManagerOrdersScreen extends ConsumerWidget {
  const D1ManagerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerOrdersProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الطلبات', subtitle: 'كل الطلبات المفتوحة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerOrdersProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'الطلبات الأقدم بتظهر الأول.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'طلبات', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'متأخر',
                      value: formatNumberAr(list.where((o) => o.isLate).length),
                      tone: D1StatTone.bad,
                    ),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'عليها فلوس',
                      value: formatNumberAr(list.where((o) => o.remaining > 0).length),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: row.orderNumber,
                  subtitle: [
                    row.customerName,
                    if (row.categoryName.isNotEmpty) row.categoryName,
                    row.stageLabel,
                    if (row.isLate && row.daysLate > 0) 'فات ${formatNumberAr(row.daysLate)} يوم',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  money: row.remaining > 0 ? 'متبقي ${formatEgpAr(row.remaining)}' : '',
                  status: d1StatusAr(row.status),
                  amount: row.total > 0 ? formatEgpAr(row.total) : '',
                  flag: row.isLate ? 'متأخر' : '',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          D1ManagerOrderDetailScreen(orderId: row.id))),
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

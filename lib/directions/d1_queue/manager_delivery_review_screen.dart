// اتجاه ١ — مراجعة التسليم.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerDeliveryReviewScreen extends ConsumerWidget {
  const D1ManagerDeliveryReviewScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerDeliveriesProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'مراجعة التسليم', subtitle: 'التسليم برصيد ناقص'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerDeliveriesProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش بيانات',
              message: 'لسه مفيش حاجة هنا.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              for (final r in rows.take(30)) ...[
                D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      D1Row(label: 'الطلب', value: '${r['order_number'] ?? '—'}', strong: true),
                      D1Row(label: 'العميل', value: '${r['customer_name'] ?? '—'}'),
                      D1Row(
                        label: 'الرصيد المتبقي',
                        value: formatEgpAr(((r['outstanding_amount_egp'] as num?) ?? 0).toDouble()),
                        strong: true,
                      ),
                      D1Row(
                        label: 'التسليم',
                        value: formatDateArOr('${r['delivered_at'] ?? ''}'),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: D1RunButton(
                              label: 'سجّل الملاحظة',
                              done: 'الملاحظة اتسجلت',
                              run: () async {
                                await staffReviewUnpaidDelivery(
                                  deliveryId: '${r['id'] ?? ''}',
                                  notes: 'الرصيد لسه ناقص عند التسليم',
                                );
                                ref.invalidate(managerDeliveriesProvider);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  static List<Map<String, dynamic>> _rows(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      return [raw.cast<String, dynamic>()];
    }
    return const [];
  }

  static String _money(Map<String, dynamic> row) {
    final v = row['total'] ?? row['total_egp'] ?? row['amount_egp'] ?? row['margin_egp'] ?? row['revenue'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

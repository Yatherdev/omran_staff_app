// اتجاه ١ — الإنتاج عند المدير.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_production_order_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerProductionScreen extends ConsumerWidget {
  const D1ManagerProductionScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerProductionProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الإنتاج عند المدير', subtitle: 'اللي في الورشة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerProductionProvider),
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
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'في التصنيع', value: formatNumberAr(rows.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'متأخر',
                      value: formatNumberAr(rows.where((r) => r['late'] == true).length),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final r in rows.take(30)) ...[
                D1RowCard(
                  title: '${r['order_number'] ?? '—'}',
                  subtitle: [
                    '${r['customer_name'] ?? ''}',
                    'المرحلة: ${r['stage_label'] ?? d1StatusAr('${r['stage'] ?? ''}')}',
                    'الموعد ${formatDateArOr('${r['scheduled_at'] ?? ''}')}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${r['status'] ?? ''}'),
                  amount: '',
                  flag: r['late'] == true ? 'متأخر' : '',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          D1ProductionOrderScreen(orderId: '${r['id'] ?? ''}'))),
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

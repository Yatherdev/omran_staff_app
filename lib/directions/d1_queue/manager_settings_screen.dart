// اتجاه ١ — الإعدادات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'manager_settings_edit_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerSettingsScreen extends ConsumerWidget {
  const D1ManagerSettingsScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appConfigProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الإعدادات', subtitle: 'إعدادات التطبيق'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(appConfigProvider),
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
                D1RowCard(
                  title: (r['order_number'] ?? r['title'] ?? r['name'] ?? r['key'] ?? r['id'] ?? '—').toString(),
                  subtitle: (r['customer_name'] ?? r['note'] ?? '').toString(),
                  status: d1StatusAr((r['status'] ?? r['state'] ?? '').toString()),
                  amount: _money(r),
                  // صف الإعداد بيفتح شاشة تعديله.
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const D1ManagerSettingsEditScreen(),
                    ),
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

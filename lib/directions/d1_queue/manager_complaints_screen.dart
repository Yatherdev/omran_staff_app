// اتجاه ١ — الشكاوى.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'manager_complaint_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerComplaintsScreen extends ConsumerWidget {
  const D1ManagerComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeComplaintsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الشكاوى', subtitle: 'اللي اتفتح ومستني'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeComplaintsProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'لسه مفيش بيانات.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'العدد', value: formatNumberAr(rows.length)),
              const SizedBox(height: D1.gap),
              for (final r in rows.take(40)) ...[
                D1RowCard(
                  title: (r['order_number'] ?? r['title'] ?? r['name'] ?? r['key'] ?? r['full_name'] ?? r['id'] ?? '—').toString(),
                  subtitle: (r['customer_name'] ?? r['body'] ?? r['note'] ?? '').toString(),
                  status: d1StatusAr((r['status'] ?? r['state'] ?? r['role'] ?? '').toString()),
                  amount: _money(r),
                  // صف الشكوى بيفتح الشكوى نفسها.
                  onTap: () {
                    final id = (r['id'] ?? '').toString();
                    if (id.isEmpty) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => D1ManagerComplaintScreen(complaintId: id),
                      ),
                    );
                  },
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
    final v = row['amount_egp'] ?? row['total'] ?? row['total_egp'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '';
  }
}

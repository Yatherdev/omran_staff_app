// اتجاه ١ — صندوق المهام: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_task_detail_screen.dart';

class D1ManagerTasksScreen extends ConsumerWidget {
  const D1ManagerTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerTasksProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'صندوق المهام', subtitle: 'كل حاجة مستنية تصرف'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerTasksProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'المهام بتتولد لوحدها من الأحداث.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'مهام', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'فات موعدها',
                      value: formatNumberAr(_lateCount(list)),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['title'] ?? d1TaskTypeAr('${row['type'] ?? ''}')}',
                  subtitle: [
                    if ('${row['order_number'] ?? ''}'.isNotEmpty) '${row['order_number']}',
                    if (d1TaskTypeAr('${row['type'] ?? ''}') != '—') d1TaskTypeAr('${row['type'] ?? ''}'),
                    _dueAr('${row['due_at'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${row['status'] ?? ''}'),
                  amount: '',
                  flag: _isLate('${row['due_at'] ?? ''}') ? 'فات موعدها' : '',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => D1ManagerTaskDetailScreen(
                          taskId: '${row['id'] ?? ''}'))),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  static bool _isLate(String iso) {
    final d = DateTime.tryParse(iso);
    return d != null && d.isBefore(DateTime.now());
  }

  static int _lateCount(List<Map<String, dynamic>> rows) =>
      rows.where((r) => _isLate('${r['due_at'] ?? ''}')).length;

  static String _dueAr(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return 'من غير موعد';
    final diff = d.difference(DateTime.now()).inDays;
    if (diff < 0) return 'فات موعدها ${formatNumberAr(-diff)} يوم';
    if (diff == 0) return 'النهاردة';
    return 'باقي ${formatNumberAr(diff)} يوم';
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

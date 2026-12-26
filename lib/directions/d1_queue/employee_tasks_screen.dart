// اتجاه ١ — المهام: اللي مطلوب مني أعمله، والمتأخر منه الأول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../../core/app_clock.dart';

class D1EmployeeTasksScreen extends ConsumerWidget {
  const D1EmployeeTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeTasksProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المهام', subtitle: 'اللي مطلوب منك'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeTasksProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش مهام',
              message: 'مفيش حاجة مطلوبة منك دلوقتي.',
            );
          }
          final now = appNow();
          DateTime? due(Map<String, dynamic> r) =>
              DateTime.tryParse('${r['due_at'] ?? ''}');
          final late = rows.where((r) {
            final d = due(r);
            return d != null && d.isBefore(now);
          }).toList();
          final sorted = [...rows]..sort((a, b) {
              final da = due(a), db = due(b);
              if (da == null && db == null) return 0;
              if (da == null) return 1;
              if (db == null) return -1;
              return da.compareTo(db);
            });

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'مهام', value: formatNumberAr(rows.length)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'فات موعدها', value: formatNumberAr(late.length)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    for (final r in sorted) ...[
                      D1RowCard(
                        title: '${r['title'] ?? d1TaskTypeAr('${r['type'] ?? ''}')}',
                        subtitle: [
                          if ('${r['order_number'] ?? ''}'.isNotEmpty)
                            '${r['order_number']}',
                          if (d1TaskTypeAr('${r['type'] ?? ''}') != '—') d1TaskTypeAr('${r['type'] ?? ''}'),
                          _dueAr(due(r)),
                        ].join(' · '),
                        status: d1StatusAr('${r['status'] ?? ''}'),
                        amount: '',
                        flag: (due(r)?.isBefore(now) ?? false) ? 'فات موعدها' : '',
                        // المهمة بتفتح الطلب بتاعها لو مربوطة بطلب.
                        onTap: () {
                          final requestId = '${r['request_id'] ?? ''}';
                          if (requestId.isEmpty) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => D1OrderScreen(orderId: requestId),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'ابدأ',
                action: sorted.isEmpty ? 'مفيش مهام' : 'ابدأ بأقرب مهمة',
                reason: late.isEmpty
                    ? 'مفيش حاجة فات موعدها'
                    : '${formatNumberAr(late.length)} مهمة فات موعدها',
                onPressed: () {
                  final requestId = sorted.isEmpty
                      ? ''
                      : '${sorted.first['request_id'] ?? ''}';
                  if (requestId.isEmpty) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1OrderScreen(orderId: requestId),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  static String _dueAr(DateTime? d) {
    if (d == null) return 'من غير موعد';
    final diff = d.difference(appNow()).inDays;
    if (diff < 0) return 'فات موعدها ${formatNumberAr(-diff)} يوم';
    if (diff == 0) return 'النهاردة';
    return 'باقي ${formatNumberAr(diff)} يوم';
  }
}

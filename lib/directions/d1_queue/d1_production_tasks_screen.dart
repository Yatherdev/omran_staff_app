// اتجاه ١ — مهام الورشة، بنفس سلوك `ProductionTasksScreen` بالحرف:
// نفس الـprovider (staff_list_tasks بحالة open)، نفس العدّادات، نفس الكروت،
// ونفس الوجهة عند الضغط. الفرق تصميم بس.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_board.dart';
import 'd1_permissions.dart';
import 'd1_production_order_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionTasksScreen extends ConsumerWidget {
  const D1ProductionTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(employeeTasksProvider);
    return D1Scaffold(
      appBar: StaffAppBar(
        title: 'المهام',
        subtitle: tasks.valueOrNull == null
            ? 'مهام الورشة المفتوحة'
            : tasks.valueOrNull!.isEmpty
            ? 'مفيش مهام مفتوحة'
            : '${formatCountAr(tasks.valueOrNull!.length)} مهمة مفتوحة',
      ),
      body: tasks.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeTasksProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش مهام مفتوحة',
              message: 'أول ما تتفتح مهمة على الورشة هتظهر هنا.',
            );
          }
          final high = list.where((t) => t['priority'] == 'high').length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  Expanded(
                    child: D1Stat(
                      label: 'مهام',
                      value: formatCountAr(list.length),
                    ),
                  ),
                  if (high > 0) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: D1Stat(
                        label: 'مستعجلة',
                        value: formatCountAr(high),
                        tone: D1StatTone.bad,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: D1.gap),
              for (final t in list) ...[
                D1RowCard(
                  title: (t['title'] ?? '—').toString(),
                  subtitle: [
                    if (t['order_number'] != null) 'طلب ${t['order_number']}',
                    if (t['due_at'] != null)
                      'مستحقة ${formatDateAr('${t['due_at']}')}',
                  ].join(' · '),
                  flag: t['priority'] == 'high' ? 'مستعجلة' : '',
                  onTap: t['request_id'] == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => D1ProductionOrderScreen(
                              orderId: t['request_id'].toString(),
                            ),
                          ),
                        ),
                ),
                // إغلاق المهمة من هنا: قبل كده مكنش فيه أي طريق للنجار
                // يقفل به مهمة، والمهمة كانت تفضل مفتوحة للأبد.
                // «خلّصت» للنجار (manage_production) والمالك بس.
                if (canCloseTask(ref))
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => _close(context, ref, t),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('خلّصت'),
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

  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> task,
  ) async {
    final id = task['id']?.toString() ?? '';
    if (id.isEmpty) return;
    try {
      await staffCloseTask(id);
      // المهمة اتقفلت: تتشال من قايمة الورشة وقايمة المدير واللوحة كلها.
      ref.invalidate(employeeTasksProvider);
      ref.invalidate(managerTasksProvider);
      ref.invalidate(d1BoardProvider);
      if (context.mounted) {
        staffToast(context, 'المهمة اتقفلت', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }
}

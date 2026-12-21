// اتجاه ١ — إثباتات الدفع: القايمة واللي محتاج تصرف عليه.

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

class D1ManagerProofsScreen extends ConsumerWidget {
  const D1ManagerProofsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerProofsProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'إثباتات الدفع', subtitle: 'التحويلات المستنية مراجعة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerProofsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'الإثبات الغلط بيوقف الطلب.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'العدد', value: formatNumberAr(list.length)),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: (row['order_number'] ?? row['title'] ?? row['name'] ?? row['staff_name'] ?? row['label'] ?? row['id'] ?? '—').toString(),
                  subtitle: (row['customer_name'] ?? row['employee_name'] ?? row['kind'] ?? row['note'] ?? '').toString(),
                  status: d1StatusAr((row['status'] ?? row['role'] ?? row['stage_name'] ?? '').toString()),
                  amount: _money(row),
                  flag: row['is_late'] == true ? 'متأخر' : '',
                  onTap: () => staffToast(context, 'اتجاه تجريبي: التفاصيل في الشاشة الأصلية',
                      kind: StaffToastKind.info),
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

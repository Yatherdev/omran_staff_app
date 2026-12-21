// اتجاه ١ — الإشعارات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1NotificationsScreen extends ConsumerWidget {
  const D1NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeNotificationsProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الإشعارات', subtitle: 'كل حاجة حصلت على شغلك'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeNotificationsProvider),
        ),
        data: (raw) {
          final rows = [
            for (final r in (raw is List ? raw : const []))
              if (r is Map) r.cast<String, dynamic>(),
          ];
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش جديد',
              message: 'أي تحديث على شغلك هيظهر هنا.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              for (final r in rows.take(30)) ...[
                D1RowCard(
                  title: (r['title'] ?? r['body'] ?? 'تحديث').toString(),
                  subtitle: (r['order_number'] ?? r['created_at'] ?? '').toString(),
                  onTap: () => staffToast(context, 'اتجاه تجريبي', kind: StaffToastKind.info),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

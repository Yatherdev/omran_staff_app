// اتجاه ١ — الصلاحيات: مين يقدر يعمل إيه، من القاعدة نفسها (قراءة بس).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

/// مصفوفة الصلاحيات الحقيقية: `staff_permission_matrix()` بترجّع
/// {roles: [...], permissions: [...], grants: {role: [permission, ...]}}.
final staffPermissionMatrixProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await Supabase.instance.client
      .rpc<dynamic>('staff_permission_matrix')
      .timeout(const Duration(seconds: 10));
  if (res is Map) return Map<String, dynamic>.from(res);
  return const <String, dynamic>{};
});

class D1ManagerPermissionsScreen extends ConsumerWidget {
  const D1ManagerPermissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(staffPermissionMatrixProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(
          title: 'الصلاحيات', subtitle: 'من القاعدة — قراءة بس'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(staffPermissionMatrixProvider),
        ),
        data: (matrix) {
          final grants = (matrix['grants'] as Map?) ?? const {};
          final roles = [
            for (final r in (matrix['roles'] as List?) ?? const []) '$r',
          ];
          if (grants.isEmpty) {
            return const D1Empty(
              title: 'مفيش صلاحيات مسجلة',
              message: 'جدول الصلاحيات فاضي في القاعدة.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(
                label: 'أدوار',
                value: '${roles.length}',
              ),
              const SizedBox(height: D1.gap),
              for (final role in roles) ...[
                if (grants[role] is List)
                  D1Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          staffRoleAr(role),
                          style: StaffText.of(context)
                              .s(14, FontWeight.w700, AppColors.heading),
                        ),
                        const SizedBox(height: 6),
                        for (final p in (grants[role] as List))
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '• ${permissionAr('$p')}',
                              style: StaffText.of(context).s(
                                  12.5, FontWeight.w400, AppColors.staffLabel),
                            ),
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
}

// اتجاه ١ — الحساب: دورك وصلاحياتك وإزاي تخرج.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_split.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1AccountScreen extends ConsumerWidget {
  const D1AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(staffSessionProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الحساب', subtitle: 'دورك وإعداداتك'),
      body: session.when(
        loading: () => const D1Loading(rows: 2),
        error: (e, _) => const D1Error(message: 'مش قادرين نجيب بيانات حسابك'),
        data: (s) {
          if (s == null) {
            return const D1Empty(title: 'مش مسجّل دخول', message: 'سجّل دخول الأول.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(label: 'الدور', value: staffRoleAr(s.area), strong: true),
                    D1Row(label: 'الصلاحيات', value: formatNumberAr(s.permissions.length)),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              D1QuickActions(actions: [
                ('تسجيل الخروج', Icons.logout, () => staffToast(context,
                    'اتجاه تجريبي: الخروج في الشاشة الأصلية', kind: StaffToastKind.info)),
              ]),
            ],
          );
        },
      ),
    );
  }
}

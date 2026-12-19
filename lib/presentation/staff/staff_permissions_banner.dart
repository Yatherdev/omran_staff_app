import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth/staff_session.dart';
import 'staff_data_display.dart';

/// بيوضح للموظف ليه الأزرار الكتابية مقفولة لما الصلاحيات مش مقروءة.
/// بيختفي خالص لما الصلاحيات تكون معروفة.
class StaffPermissionsBanner extends ConsumerWidget {
  const StaffPermissionsBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warning = staffSessionNow(ref)?.permissionsWarning;
    if (warning == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StaffNote(text: warning),
    );
  }
}

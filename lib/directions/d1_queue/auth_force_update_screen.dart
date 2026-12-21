// اتجاه ١ — تحديث إجباري: بيقول ليه وبيعمل إيه.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ForceUpdateScreen extends StatelessWidget {
  const D1ForceUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'تحديث مطلوب'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(D1.gutter),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: D1Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('لازم تحدّث التطبيق',
                      style: StaffText.of(context).s(15, FontWeight.w700, AppColors.heading)),
                  const SizedBox(height: 6),
                  Text('النسخة اللي معاك قديمة ومش هتقدر تسجّل شغل صح عليها.',
                      style: StaffText.of(context).s(12.5, FontWeight.w400, AppColors.staffLabel)),
                  const SizedBox(height: 12),
                  StaffButton(
                    label: 'افتح المتجر',
                    onPressed: () => staffToast(context, 'اتجاه تجريبي: التحديث في الشاشة الأصلية',
                        kind: StaffToastKind.info),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

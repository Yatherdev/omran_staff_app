// اتجاه ١ — تحديث إجباري: بيقول ليه وبيعمل إيه.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
    return D1Scaffold(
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
                    label: 'افتح المتجر وحدّث',
                    // إجباري: مفيش «بعدين»، الزرار بيفتح المتجر على التطبيق.
                    onPressed: () async {
                      final opened = await launchUrl(
                        Uri.parse('market://details?id=com.omranco.staff'),
                        mode: LaunchMode.externalApplication,
                      ).catchError((_) => false);
                      if (opened) return;
                      final web = await launchUrl(
                        Uri.parse(
                            'https://play.google.com/store/apps/details?id=com.omranco.staff'),
                        mode: LaunchMode.externalApplication,
                      ).catchError((_) => false);
                      if (!web && context.mounted) {
                        staffToast(
                            context, 'مش لاقي المتجر — حدّث التطبيق يدويًا',
                            kind: StaffToastKind.error);
                      }
                    },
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

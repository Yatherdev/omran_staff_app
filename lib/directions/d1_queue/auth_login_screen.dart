// اتجاه ١ — تسجيل الدخول: خطوة واحدة واضحة، والغلط بيقول سببه.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1LoginScreen extends StatelessWidget {
  const D1LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'دخول الموظفين'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(D1.gutter),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('اسم المستخدم والباسورد',
                          style: StaffText.of(context).s(15, FontWeight.w700, AppColors.heading)),
                      const SizedBox(height: 6),
                      Text('الحساب بيتعمل من المدير — مفيش تسجيل جديد من هنا.',
                          style: StaffText.of(context)
                              .s(12, FontWeight.w400, AppColors.staffQuietText)),
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
                SizedBox(
                  width: double.infinity,
                  child: StaffButton(
                    label: 'دخول',
                    onPressed: () => staffToast(context, 'اتجاه تجريبي: الدخول في الشاشة الأصلية',
                        kind: StaffToastKind.info),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

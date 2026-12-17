import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/theme.dart';
import '../staff_scaffold.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_toast.dart';

/// M-06 maintenance screen.
class StaffMaintenanceScreen extends StatelessWidget {
  const StaffMaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الصيانة', onClose: _noop),
      body: StaffBody(
        children: [ Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              child: Text('التطبيق تحت الصيانة',
                  style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(17),
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading)),
            ),
            SizedBox(height: 10),
            Center(
              child: Text(
                'بنحدّث النظام دلوقتي. جرّب تاني بعد شوية، والشغل المحفوظ مش هيتأثر.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(13),
                    color: AppColors.staffTableText),
              ),
            ),
            SizedBox(height: 20),
            StaffButton(
              label: 'حدّث الصفحة',
              onPressed: () => context.go('/home'),
            ),
            SizedBox(height: 24),
            Center(
              child: Text('آخر تحديث ٩:٢٠ · الإصدار ٢٫١',
                  style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(11.5),
                      color: AppColors.staffLabel)),
            ),
          ],
        )],
      ),
    );
  }

  static void _noop() {}
}

/// M-07 force-update screen.
class StaffForceUpdateScreen extends StatelessWidget {
  const StaffForceUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(title: 'تحديث إجباري', onClose: () {}),
      body: StaffBody(
        children: [ Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              child: Text('محتاج تحديث إجباري',
                  style: TextStyle(
                      fontFamily: 'IBMPlexSansArabic',
                      fontSize: context.sizes.f(17),
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading)),
            ),
            SizedBox(height: 10),
            Center(
              child: Text(
                'النسخة اللي معاك أقدم من الحد الأدنى. حدّث التطبيق عشان تكمّل شغلك.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(13),
                    color: AppColors.staffTableText),
              ),
            ),
            SizedBox(height: 20),
            StaffKeyValueCard(
              title: '',
              rows: [
                StaffKeyValue(label: 'نسختك', value: '٢٫١ · بناء ٢١٤'),
                StaffKeyValue(label: 'الحد الأدنى', value: '٢٫٤ · بناء ٢٤٠'),
                StaffKeyValue(label: 'حجم التحديث', value: '١٨ ميجا'),
              ],
            ),
            SizedBox(height: 20),
            StaffButton(
              label: 'افتح المتجر وحدّث',
              onPressed: () async {
                final ok = await launchUrl(
                  Uri.parse(
                      'market://details?id=com.omranco.staff'),
                  mode: LaunchMode.externalApplication,
                ).catchError((_) => false);
                if (!ok && context.mounted) {
                  staffToast(context,
                      'مش لاقي المتجر على الجهاز — حدّث التطبيق يدويًا',
                      kind: StaffToastKind.error);
                }
              },
            ),
          ],
        )],
      ),
    );
  }

  static void _noop() {}
}

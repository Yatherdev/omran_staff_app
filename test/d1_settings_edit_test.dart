// اتجاه ١ — تعديل الإعدادات: مفتاح الصيانة بيتأكد قبل ما يتغيّر.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_settings_edit_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('تشغيل الصيانة بيطلب تأكيد، والإلغاء مبيغيّرش', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerSettingsEditScreen(),
        overrides: sampleOverrides(session: staffSessionOf(roles: ['owner'])),
        size: phoneSize);

    expect(find.text('التطبيق شغال'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('تقفل التطبيق على الكل؟'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(find.text('التطبيق شغال'), findsOneWidget,
        reason: 'الإلغاء مبيغيّرش الوضع');
  });

  testWidgets('حساب مش مالك بيشوف رسالة ومفيش حقول', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerSettingsEditScreen(),
        overrides: sampleOverrides(
            session: staffSessionOf(roles: ['carpenter'])),
        size: phoneSize);

    expect(find.text('للمالك بس'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}

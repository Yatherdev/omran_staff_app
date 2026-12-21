// اتجاه ١ — الدخول: زرار الدخول مقفول لحد ما الاتنين يتكتبوا.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/auth_login_screen.dart';
import 'package:omran_staff/presentation/staff/staff_controls.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  StaffButton loginButton(WidgetTester tester) => tester.widget<StaffButton>(
      find.ancestor(
          of: find.text('دخول'), matching: find.byType(StaffButton)));

  testWidgets('الدخول مقفول والمسودة فاضية', (tester) async {
    await pumpStaffScreen(tester, const D1LoginScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    expect(loginButton(tester).onPressed, isNull);
  });

  testWidgets('الدخول بيفتح لما الاتنين يتكتبوا', (tester) async {
    await pumpStaffScreen(tester, const D1LoginScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.first, 'ahmed');
    await tester.pump();
    expect(loginButton(tester).onPressed, isNull,
        reason: 'الباسورد لسه فاضي');

    await tester.enterText(fields.last, 'secret');
    await tester.pump();
    expect(loginButton(tester).onPressed, isNotNull);
  });
}

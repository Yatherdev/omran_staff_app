// نسخة اتجاه ١ من مهام الورشة: نفس السلوك بالحرف — نفس الـprovider،
// نفس العدّادات، نفس الوجهة عند الضغط.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_tasks_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('بتعرض مهام مفتوحة بعددها', (tester) async {
    await pumpStaffScreen(tester, const D1ProductionTasksScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    expect(find.text('دفعة مستنية تأكيد'), findsOneWidget);
    expect(find.text('المهام'), findsWidgets);
    expect(find.text('٣ مهمة مفتوحة'), findsOneWidget);
  });

  testWidgets('الضغط على مهمة بيفتح أمر الإنتاج', (tester) async {
    await pumpStaffScreen(tester, const D1ProductionTasksScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    await tester.tap(find.text('دفعة مستنية تأكيد'));
    await tester.pumpAndSettle();
    expect(find.byType(D1ProductionOrderScreen), findsOneWidget);
  });

  testWidgets('فاضية بتقول مفيش مهام', (tester) async {
    await pumpStaffScreen(tester, const D1ProductionTasksScreen(),
        overrides: sampleOverrides(empty: true), size: phoneSize);

    expect(find.text('مفيش مهام مفتوحة'), findsWidgets);
  });

  testWidgets('لقطة', (tester) async {
    await pumpStaffScreen(tester, const D1ProductionTasksScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    await expectStaffGolden(tester, 'd1_p_tasks', dir: 'goldens_d1');
  });
}

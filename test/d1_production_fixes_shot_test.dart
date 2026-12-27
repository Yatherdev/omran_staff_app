// شاشات النجار بعد إصلاحات التأخير والتسليم وإغلاق المهام.
//
// الريندرز دي هي الدليل البصري على المقاسين: أمر الإنتاج · المهام · التأخير.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_delay_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_tasks_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('أمر الإنتاج — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionOrderScreen(orderId: 'r-1'),
        size: size,
        overrides: sampleOverrides(),
      );
      await expectStaffGolden(tester, 'd1_prod_order_$name',
          dir: 'goldens_d1');
    });

    testWidgets('مهام الورشة — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionTasksScreen(),
        size: size,
        overrides: sampleOverrides(),
      );
      await expectStaffGolden(tester, 'd1_prod_tasks_$name',
          dir: 'goldens_d1');
    });

    testWidgets('تسجيل التأخير — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionDelayScreen(orderId: 'r-1'),
        size: size,
        overrides: sampleOverrides(),
      );
      await expectStaffGolden(tester, 'd1_prod_delay_$name',
          dir: 'goldens_d1');
    });
  }

  testWidgets('شاشة التأخير بتقرا العميل وموعد التسليم من مكانهم الصح',
      (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ProductionDelayScreen(orderId: 'r-1'),
      size: const Size(1024, 768),
      overrides: sampleOverrides(),
    );
    expect(find.text('كريم سيد'), findsOneWidget);
    expect(find.text('2026-12-24'), findsWidgets);
  });
}

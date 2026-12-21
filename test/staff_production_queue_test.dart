// عطل النجار: أوامر الورشة لازم تشمل الطلب المتعاقد عليه قبل ما يبدأ،
// وتاب المهام لازم يعرض مهام حقيقية من staff_list_tasks مش إشعارات.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/presentation/staff/production/production_orders_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_tasks_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('أوامر الورشة بتعرض الطلب المتعاقد عليه قبل بدء التنفيذ',
      (tester) async {
    await pumpStaffScreen(tester, const ProductionOrdersScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    // الطلب المتعاقد عليه ظاهر بمرحلة «مستني البدء» و٠ من ٥ مراحل.
    expect(find.text('مستني البدء · ٠ من ٥'), findsOneWidget);
    // والطلب اللي في التصنيع بيعرض عدّاد المراحل.
    expect(find.text('قيد التصنيع · ١ من ٥'), findsOneWidget);
    // شرايط المراحل الخمسة كاملة.
    expect(find.text('التسليم'), findsWidgets);
    expect(find.text('التجميع'), findsOneWidget);
  });

  testWidgets('أوامر الورشة — golden', (tester) async {
    await pumpStaffScreen(tester, const ProductionOrdersScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    await expectStaffGolden(tester, 'p_orders_queue');
  });

  testWidgets('تاب المهام بيعرض مهام حقيقية', (tester) async {
    await pumpStaffScreen(tester, const ProductionTasksScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    expect(find.text('دفعة مستنية تأكيد'), findsOneWidget);
    expect(find.text('المهام'), findsOneWidget);
  });

  testWidgets('تاب المهام — golden', (tester) async {
    await pumpStaffScreen(tester, const ProductionTasksScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    await expectStaffGolden(tester, 'p_tasks');
  });
}

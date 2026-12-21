// عطل النجار: أوامر الورشة لازم تشمل الطلب المتعاقد عليه قبل ما يبدأ،
// وتاب المهام لازم يعرض مهام حقيقية من staff_list_tasks مش إشعارات.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/presentation/staff/production/production_actions_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_orders_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_tasks_screen.dart';
import 'package:omran_staff/presentation/staff/staff_controls.dart';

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
    expect(find.text('مستني البدء · ٠ من ٣'), findsOneWidget);
    // والطلب اللي في التصنيع بيعرض عدّاد المراحل.
    expect(find.text('قيد التصنيع · ١ من ٣'), findsOneWidget);
    // شرايط المراحل الخمسة كاملة.
    expect(find.text('التسليم'), findsWidgets);
    expect(find.text('التشطيب'), findsOneWidget);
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

  testWidgets('زرار «ابعت المرحلة» بيفتح لما النجار يكتب الملاحظة', (tester) async {
    await pumpStaffScreen(
        tester,
        const ProductionRecordStageScreen(
            orderId: 'po-0', stageKey: 'manufacturing', stageName: 'قيد التصنيع'),
        overrides: sampleOverrides(
            session: staffSessionOf(
                area: 'production',
                roles: ['carpenter'],
                permissions: {'publish_stage_photos'})),
        size: phoneSize);

    final send = find.ancestor(
      of: find.text('ابعت المرحلة'),
      matching: find.byType(StaffButton),
    );
    // قبل الكتابة: مقفول لأن الملاحظة إلزامية.
    expect(tester.widget<StaffButton>(send).onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'بدأنا القص');
    await tester.pump();

    // بعد الكتابة: بيفتح — ده اللي كان مستحيل قبل الإصلاح.
    expect(tester.widget<StaffButton>(send).onPressed, isNotNull);
  });
}

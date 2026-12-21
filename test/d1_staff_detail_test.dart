// اتجاه ١ — تفاصيل الموظف: بيانات من managerStaffProvider مش صفوف عامة.

import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_staff_detail_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('بتعرض اسم الموظف واسم المستخدم وحالته وأدواره', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerStaffDetailScreen(),
        overrides: sampleOverrides(), size: tabletSize);

    expect(find.text('أحمد ياسر'), findsWidgets);
    expect(find.text('ahmed'), findsOneWidget);
    expect(find.text('نشط'), findsOneWidget);
    expect(find.text('مالك'), findsOneWidget);
  });

  testWidgets('المبلغ المفقود بيتعرض «—» مش فاضي', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerStaffDetailScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    expect(find.text('—'), findsWidgets);
  });
}

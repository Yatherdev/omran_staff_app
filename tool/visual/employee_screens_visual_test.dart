import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/employee/employee_comm_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_orders_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_review_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_tabs_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_unit_specs_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_verification_screen.dart';

import '../../test/support/staff_harness.dart';

/// Employee area screenshots for visual review:
///   flutter test tool/visual/employee_screens_visual_test.dart --update-goldens
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
    'emp_orders': const EmployeeOrdersScreen(),
    'emp_money': const EmployeeMoneyScreen(),
    'emp_notifications': const EmployeeNotificationsScreen(),
    'emp_tasks': const EmployeeTasksScreen(),
    'emp_conversations': const EmployeeConversationsScreen(),
    'emp_complaints': const EmployeeComplaintsScreen(),
    'emp_verification': const EmployeeVerificationScreen(),
    'emp_review': const EmployeeReviewScreen(orderId: 'r-1'),
    'emp_unit_specs': const EmployeeUnitSpecsScreen(orderId: 'r-1', unitId: 'u-1'),
  };

  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(
        tester,
        entry.value,
        overrides: sampleOverrides(session: staffSessionOf(area: 'employee')),
        size: tabletSize,
      );
      await expectStaffGolden(tester, entry.key, dir: 'goldens_employee');
      expect(tester.takeException(), isNull);
    });
  }
}

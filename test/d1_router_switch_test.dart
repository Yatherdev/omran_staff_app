// التبديل للاتجاه ١: خريطة التابات لكل دور مقفولة بتست،
// وصورة لكل شاشة رئيسية في كل دور.
//
// ملاحظة: ده رندر widget-test مش محاكي. الأرقام كلها من الـfixtures.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_production_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_tasks_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_money_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_new_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_notifications_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturers_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_materials_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_screens.dart';
import 'package:omran_staff/presentation/staff/staff_router.dart';
import 'package:omran_staff/presentation/staff/staff_shell.dart';

import 'support/staff_harness.dart';

Future<void> pumpRole(WidgetTester tester, String area, {int tab = 0}) async {
  final session = staffSessionOf(area: area);
  await pumpStaffScreen(
    tester,
    StaffRoleHome(session: session),
    overrides: sampleOverrides(session: session),
    size: tabletSize,
  );
  if (tab > 0) {
    // تابلت = rail جانبي، موبايل = بار تحت. التست بيشتغل على التابلت.
    final nav = find.byWidgetPredicate(
        (w) => w is StaffRail || w is StaffBottomNav);
    final label = StaffRoleHome.labels[area]![tab];
    await tester.tap(find.descendant(of: nav, matching: find.text(label)));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }
}

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('router: المدير — «اليوم» قديمة، الباقي اتجاه ١', (tester) async {
    await pumpRole(tester, 'manager');
    expect(find.byType(ManagerDashboardScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_manager_home', dir: 'goldens_d1');

    await pumpRole(tester, 'manager', tab: 1);
    expect(find.byType(D1ManagerOrdersScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_manager_orders', dir: 'goldens_d1');

    await pumpRole(tester, 'manager', tab: 2);
    expect(find.byType(D1ManagerPaymentsScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_manager_money', dir: 'goldens_d1');
  });

  testWidgets('router: الموظف — كل التابات اتجاه ١', (tester) async {
    await pumpRole(tester, 'employee');
    expect(find.byType(D1QueueScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_employee_queue', dir: 'goldens_d1');

    await pumpRole(tester, 'employee', tab: 1);
    expect(find.byType(D1NewOrdersScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_employee_new', dir: 'goldens_d1');

    await pumpRole(tester, 'employee', tab: 2);
    expect(find.byType(D1EmployeeMoneyScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_employee_money', dir: 'goldens_d1');

    await pumpRole(tester, 'employee', tab: 3);
    expect(find.byType(D1NotificationsScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_employee_today', dir: 'goldens_d1');
  });

  testWidgets('router: الإنتاج — اتجاه ١', (tester) async {
    await pumpRole(tester, 'production');
    expect(find.byType(D1ProductionOrdersScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_production_orders', dir: 'goldens_d1');

    await pumpRole(tester, 'production', tab: 1);
    expect(find.byType(D1ProductionTasksScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_production_tasks', dir: 'goldens_d1');
  });

  testWidgets('router: الموارد — اتجاه ١', (tester) async {
    await pumpRole(tester, 'resources');
    expect(find.byType(D1ResourcesMaterialsScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_resources_catalog', dir: 'goldens_d1');

    await pumpRole(tester, 'resources', tab: 1);
    expect(find.byType(D1ResourcesManufacturersScreen), findsOneWidget);
    await expectStaffGolden(tester, 'r_resources_makers', dir: 'goldens_d1');
  });
}

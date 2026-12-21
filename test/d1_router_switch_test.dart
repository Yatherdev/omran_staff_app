// التبديل للاتجاه ١: خريطة التابات لكل دور مقفولة بتست،
// وصورة لكل شاشة رئيسية في كل دور — على الموبايل (٣٩٠×٨٤٤) وعلى التابلت.
//
// ملاحظة: ده رندر widget-test للراوتر الحقيقي، مش محاكي. الأرقام fixtures.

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

/// مقاس الموبايل اللي أحمد بيختبر عليه.
const Size phone390 = Size(390, 844);

/// شاشة رئيسية واحدة في دور: الدور + التاب + اسم الجولدن + نوع الشاشة المتوقع.
typedef RoleTab = ({String area, int tab, String name, Type screen});

const List<RoleTab> roleTabs = [
  (area: 'manager', tab: 0, name: 'manager_home', screen: ManagerDashboardScreen),
  (area: 'manager', tab: 1, name: 'manager_orders', screen: D1ManagerOrdersScreen),
  (area: 'manager', tab: 2, name: 'manager_money', screen: D1ManagerPaymentsScreen),
  (area: 'employee', tab: 0, name: 'employee_queue', screen: D1QueueScreen),
  (area: 'employee', tab: 1, name: 'employee_followup', screen: D1NewOrdersScreen),
  (area: 'employee', tab: 2, name: 'employee_money', screen: D1EmployeeMoneyScreen),
  (area: 'employee', tab: 3, name: 'employee_today', screen: D1NotificationsScreen),
  (area: 'production', tab: 0, name: 'production_orders', screen: D1ProductionOrdersScreen),
  (area: 'production', tab: 1, name: 'production_tasks', screen: D1ProductionTasksScreen),
  (area: 'resources', tab: 0, name: 'resources_catalog', screen: D1ResourcesMaterialsScreen),
  (area: 'resources', tab: 1, name: 'resources_makers', screen: D1ResourcesManufacturersScreen),
];

Future<void> pumpRole(WidgetTester tester, RoleTab t, Size size) async {
  final session = staffSessionOf(area: t.area);
  await pumpStaffScreen(
    tester,
    StaffRoleHome(session: session),
    overrides: sampleOverrides(session: session),
    size: size,
  );
  if (t.tab > 0) {
    // موبايل = بار تحت، تابلت = rail جانبي.
    final nav = find.byWidgetPredicate(
        (w) => w is StaffRail || w is StaffBottomNav);
    final label = StaffRoleHome.labels[t.area]![t.tab];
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

  // الخريطة: كل تاب بيفتح شاشة اتجاه ١ الصح، والمدير «اليوم» قديمة.
  for (final t in roleTabs) {
    testWidgets('router ${t.area}/${t.tab} = ${t.screen}', (tester) async {
      await pumpRole(tester, t, phone390);
      expect(find.byType(t.screen), findsOneWidget,
          reason: '${t.area} تاب ${t.tab} لازم يفتح ${t.screen}');
    });
  }

  // الصور: موبايل أولًا (اللي أحمد بيختبر عليه)، وبعده التابلت.
  group('صور الموبايل ٣٩٠×٨٤٤', () {
    for (final t in roleTabs) {
      testWidgets('phone ${t.name}', (tester) async {
        await pumpRole(tester, t, phone390);
        await expectStaffGolden(tester, 'p_${t.name}', dir: 'goldens_d1');
      });
    }
  });

  group('صور التابلت ١٠٢٤×٧٦٨', () {
    for (final t in roleTabs) {
      testWidgets('tablet ${t.name}', (tester) async {
        await pumpRole(tester, t, tabletSize);
        await expectStaffGolden(tester, 'r_${t.name}', dir: 'goldens_d1');
      });
    }
  });
}

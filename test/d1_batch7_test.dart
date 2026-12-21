// اتجاه ١ — الدفعة ٧: المصادقة والحالات والإشعارات (٥).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/auth_account_screen.dart';
import 'package:omran_staff/directions/d1_queue/auth_force_update_screen.dart';
import 'package:omran_staff/directions/d1_queue/auth_login_screen.dart';
import 'package:omran_staff/directions/d1_queue/auth_maintenance_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_notifications_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  final screens = <String, Widget>{
    'd1_login': const D1LoginScreen(),
    'd1_account': const D1AccountScreen(),
    'd1_maintenance': const D1MaintenanceScreen(),
    'd1_force_update': const D1ForceUpdateScreen(),
    'd1_notifications': const D1NotificationsScreen(),
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

// اتجاه ١ — الدفعة ٤: شاشات المدير (١٢).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_audit_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_bookings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_customers_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_deliveries_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_margins_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_proofs_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_refunds_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_tasks_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_team_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_warranties_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
    'd1_m_orders': const D1ManagerOrdersScreen(),
    'd1_m_tasks': const D1ManagerTasksScreen(),
    'd1_m_payments': const D1ManagerPaymentsScreen(),
    'd1_m_proofs': const D1ManagerProofsScreen(),
    'd1_m_refunds': const D1ManagerRefundsScreen(),
    'd1_m_customers': const D1ManagerCustomersScreen(),
    'd1_m_margins': const D1ManagerMarginsScreen(),
    'd1_m_audit': const D1ManagerAuditScreen(),
    'd1_m_team': const D1ManagerTeamScreen(),
    'd1_m_bookings': const D1ManagerBookingsScreen(),
    'd1_m_deliveries': const D1ManagerDeliveriesScreen(),
    'd1_m_warranties': const D1ManagerWarrantiesScreen(),
  };

  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value,
          overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

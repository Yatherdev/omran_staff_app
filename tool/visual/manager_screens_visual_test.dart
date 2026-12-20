import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/manager/manager_admin_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_bookings_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_comms_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_customers_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_delivery_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_money_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_payments_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_production_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_team_screens.dart';

import '../../test/support/staff_harness.dart';

/// Manager area: every screen renders with sample data and matches its golden.
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
    'manager_dashboard': const ManagerDashboardScreen(),
    'manager_orders': const ManagerOrdersScreen(),
    'manager_tasks': const ManagerTasksScreen(),
    'manager_payments': const ManagerPaymentsScreen(),
    'manager_payments_by_method': const ManagerPaymentsByMethodScreen(),
    'manager_proofs_log': const ManagerProofsLogScreen(),
    'manager_margins': const ManagerMarginsScreen(),
    'manager_reports': const ManagerReportsScreen(),
    'manager_audit': const ManagerAuditScreen(),
    'manager_settings': const ManagerSettingsScreen(),
    'manager_customers': const ManagerCustomersScreen(),
    'manager_team': const ManagerTeamScreen(),
    'manager_permissions': const ManagerPermissionsScreen(),
    'manager_production': const ManagerProductionScreen(),
    'manager_bookings': const ManagerBookingsScreen(),
    'manager_conversations': const ManagerConversationsScreen(),
    'manager_complaints': const ManagerComplaintsScreen(),
    'manager_unpaid_deliveries': const ManagerUnpaidDeliveriesScreen(),
    'manager_delivered': const ManagerDeliveredScreen(),
    'manager_warranties': const ManagerWarrantiesScreen(),
    'manager_refunds': const ManagerRefundsScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders', (tester) async {
      await pumpStaffScreen(
        tester,
        entry.value,
        overrides: sampleOverrides(),
        size: tabletSize,
      );
      expect(tester.takeException(), isNull);
      await expectStaffGolden(tester, entry.key);
    });
  }
}

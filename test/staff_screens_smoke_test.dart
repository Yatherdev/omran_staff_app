import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/auth/staff_account_screen.dart';
import 'package:omran_staff/presentation/staff/auth/staff_login_screen.dart';
import 'package:omran_staff/presentation/staff/auth/staff_system_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_comm_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_flow_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_order_detail_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_order_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_orders_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_photo_notes_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_unit_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_unit_specs_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_quote_builder_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_quote_document_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_review_replies_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_review_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_stages_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_status_change_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_tabs_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_verification_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_admin_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_bookings_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_comms_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_contract_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_customers_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_delivery_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_money_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_order_actions_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_order_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_payments_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_production_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_settings_edit_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_staff_account_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_team_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_actions_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_misc_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_orders_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_stages_screen.dart';
import 'package:omran_staff/presentation/staff/resources/resources_customer_view_screen.dart';
import 'package:omran_staff/presentation/staff/resources/resources_edit_screens.dart';
import 'package:omran_staff/presentation/staff/resources/resources_manufacturers_screens.dart';
import 'package:omran_staff/presentation/staff/resources/resources_materials_screens.dart';
import 'package:omran_staff/presentation/staff/staff_customer_order_view.dart';
import 'package:omran_staff/presentation/staff/staff_gallery.dart';
import 'package:omran_staff/presentation/staff/staff_photo_gallery.dart';

import 'support/screen_catalog.dart';
import 'support/staff_harness.dart';

/// Every screen in the app, rendered with sample data and with empty data.
///
/// The rule this test enforces: no screen throws while building. A red
/// screen in debug is a failed build, so an empty list, a missing key or a
/// failed read must land on the screen's own empty/error state instead.
void main() {
  setUpAll(loadStaffFonts);

  final screens = staffScreenCatalog();

  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders with data', (tester) async {
      await pumpStaffScreen(tester, entry.value,
          overrides: sampleOverrides(), size: phoneSize);
      expect(tester.takeException(), isNull, reason: '${entry.key} (data)');
    });

    testWidgets('${entry.key} renders empty', (tester) async {
      await pumpStaffScreen(tester, entry.value,
          overrides: sampleOverrides(empty: true), size: phoneSize);
      expect(tester.takeException(), isNull, reason: '${entry.key} (empty)');
    });
  }
}

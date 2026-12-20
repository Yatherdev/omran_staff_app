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

import 'support/staff_harness.dart';

/// Every screen in the app, rendered with sample data and with empty data.
///
/// The rule this test enforces: no screen throws while building. A red
/// screen in debug is a failed build, so an empty list, a missing key or a
/// failed read must land on the screen's own empty/error state instead.
void main() {
  setUpAll(loadStaffFonts);

  final screens = <String, Widget>{
    // Auth / system
    'auth_login': const StaffLoginScreen(),
    'auth_account': const StaffAccountScreen(),
    'auth_maintenance': const StaffMaintenanceScreen(),
    'auth_force_update': const StaffForceUpdateScreen(),
    // Employee
    'employee_orders': const EmployeeOrdersScreen(),
    'employee_new_orders': const EmployeeNewOrdersScreen(),
    'employee_money': const EmployeeMoneyScreen(),
    'employee_notifications': const EmployeeNotificationsScreen(),
    'employee_tasks': const EmployeeTasksScreen(),
    'employee_verification': const EmployeeVerificationScreen(),
    'employee_conversations': const EmployeeConversationsScreen(),
    'employee_complaints': const EmployeeComplaintsScreen(),
    'employee_order_detail': const EmployeeOrderDetailScreen(orderId: 'r-1'),
    'employee_order_hub': const EmployeeOrderHubScreen(orderId: 'r-1'),
    'employee_intake': const EmployeeIntakeScreen(orderId: 'r-1'),
    'employee_review': const EmployeeReviewScreen(orderId: 'r-1'),
    'employee_review_sent': const EmployeeReviewSentScreen(orderId: 'r-1'),
    'employee_preview': const EmployeePreviewScreen(orderId: 'r-1'),
    'employee_review_replies': const StaffReviewRepliesScreen(orderId: 'r-1'),
    'employee_stages': const EmployeeStagesScreen(orderId: 'r-1'),
    'employee_delivery': const EmployeeDeliveryScreen(orderId: 'r-1'),
    'employee_status_change': const EmployeeStatusChangeScreen(
        orderId: 'r-1', currentStatus: 'quoted'),
    'employee_contract': const EmployeeContractScreen(orderId: 'r-1'),
    'employee_payments': const EmployeePaymentsScreen(orderId: 'r-1'),
    'employee_chat': const EmployeeChatScreen(orderId: 'r-1'),
    'employee_photo_notes': const EmployeePhotoNotesScreen(orderId: 'r-1'),
    'employee_quote_builder': const EmployeeQuoteBuilderScreen(orderId: 'r-1'),
    'employee_quote_document': const EmployeeQuoteDocumentScreen(
        orderId: 'r-1', versionId: 'v-1'),
    'employee_unit': const EmployeeUnitScreen(orderId: 'r-1', unitId: 'u-1'),
    'employee_unit_specs':
        const EmployeeUnitSpecsScreen(orderId: 'r-1', unitId: 'u-1'),
    'employee_customer': const EmployeeCustomerScreen(orderId: 'r-1'),
    // Manager
    'manager_dashboard': const ManagerDashboardScreen(),
    'manager_orders': const ManagerOrdersScreen(),
    'manager_tasks': const ManagerTasksScreen(),
    'manager_task_detail': const ManagerTaskDetailScreen(taskId: 't-1'),
    'manager_order_detail': const ManagerOrderDetailScreen(orderId: 'r-1'),
    'manager_order_photos': const ManagerOrderPhotosScreen(orderId: 'r-1'),
    'manager_order_materials': const ManagerOrderMaterialsScreen(orderId: 'r-1'),
    'manager_quote_detail': const ManagerQuoteDetailScreen(orderId: 'r-1'),
    'manager_status_guide': const ManagerStatusGuideScreen(),
    'manager_contract': const ManagerContractScreen(orderId: 'r-1'),
    'manager_review': const ManagerReviewScreen(orderId: 'r-1'),
    'manager_payments': const ManagerPaymentsScreen(),
    'manager_payments_by_method': const ManagerPaymentsByMethodScreen(),
    'manager_proofs_log': const ManagerProofsLogScreen(),
    'manager_proof': const ManagerProofScreen(proofId: 'pf-1'),
    'manager_margins': const ManagerMarginsScreen(),
    'manager_margin_detail': const ManagerMarginDetailScreen(orderId: 'r-1'),
    'manager_refunds': const ManagerRefundsScreen(),
    'manager_production': const ManagerProductionScreen(),
    'manager_bookings': const ManagerBookingsScreen(),
    'manager_bookings_calendar': const ManagerBookingsScreen(calendar: true),
    'manager_booking_detail': const ManagerBookingDetailScreen(bookingId: 'b-1'),
    'manager_slot_settings': const ManagerSlotSettingsScreen(),
    'manager_conversations': const ManagerConversationsScreen(),
    'manager_complaints': const ManagerComplaintsScreen(),
    'manager_complaint': const ManagerComplaintScreen(complaintId: 'cp-1'),
    'manager_unpaid_deliveries': const ManagerUnpaidDeliveriesScreen(),
    'manager_delivery_review': const ManagerDeliveryReviewScreen(deliveryId: 'd-1'),
    'manager_delivered': const ManagerDeliveredScreen(),
    'manager_warranties': const ManagerWarrantiesScreen(),
    'manager_customers': const ManagerCustomersScreen(),
    'manager_team': const ManagerTeamScreen(),
    'manager_permissions': const ManagerPermissionsScreen(),
    'manager_create_staff': const ManagerCreateStaffScreen(),
    'manager_staff_detail': const ManagerStaffDetailScreen(profileId: 's-1'),
    'manager_settings': const ManagerSettingsScreen(),
    'manager_settings_edit': const ManagerSettingsEditScreen(),
    'manager_reports': const ManagerReportsScreen(),
    'manager_audit': const ManagerAuditScreen(),
    // Production
    'production_orders': const ProductionOrdersScreen(),
    'production_order': const ProductionOrderScreen(orderId: 'r-1'),
    'production_stages': const ProductionStagesScreen(orderId: 'r-1'),
    'production_record_stage': const ProductionRecordStageScreen(
        orderId: 'r-1', stageKey: 'manufacturing', stageName: 'تصنيع'),
    'production_delay': const ProductionDelayScreen(orderId: 'r-1'),
    'production_remake': const ProductionRemakeScreen(orderId: 'r-1'),
    'production_notifications': const ProductionNotificationsScreen(),
    'production_offline': const ProductionOfflineScreen(),
    // Resources
    'resources_materials': const ResourcesMaterialsScreen(),
    'resources_material': const ResourcesMaterialScreen(colorId: 'm-1'),
    'resources_add_material': const ResourcesAddMaterialScreen(),
    'resources_colors': const ResourcesColorsScreen(manufacturerId: 'mf-1'),
    'resources_manufacturers': const ResourcesManufacturersScreen(),
    'resources_manufacturer': const ResourcesManufacturerScreen(manufacturerId: 'mf-1'),
    'resources_add_manufacturer': const ResourcesAddManufacturerScreen(),
    'resources_customer_view': const ResourcesCustomerViewScreen(),
    // Shared
    'customer_order_view': const CustomerOrderViewScreen(orderId: 'r-1'),
    'staff_gallery': const StaffGalleryScreen(),
    'staff_photo_viewer': const StaffPhotoViewerScreen(paths: ['a.jpg']),
  };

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

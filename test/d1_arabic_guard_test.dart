// اتجاه ١ — حارس عربي: ممنوع تاريخ ISO أو حالة إنجليزية في أي شاشة.
//
// بيلف على كل شاشات الاتجاه وبيقرا النصوص المرسومة فعلًا، مش الكود.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/auth_account_screen.dart';
import 'package:omran_staff/directions/d1_queue/auth_force_update_screen.dart';
import 'package:omran_staff/directions/d1_queue/auth_login_screen.dart';
import 'package:omran_staff/directions/d1_queue/auth_maintenance_screen.dart';
import 'package:omran_staff/directions/d1_queue/customer_order_view_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_contract_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_customer_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_delivery_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_delay_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_notifications_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_offline_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_record_stage_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_remake_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_stages_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_review_replies_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_review_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_stages_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_status_change_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';
import 'package:omran_staff/directions/d1_queue/d1_unit_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_unit_specs_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_chat_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_complaints_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_conversations_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_intake_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_money_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_new_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_notifications_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_photo_notes_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_preview_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_quote_builder_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_review_sent_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_tasks_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_verification_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_audit_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_booking_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_bookings_calendar_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_bookings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_complaint_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_complaints_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_contract_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_conversations_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_create_staff_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_customers_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_delivered_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_deliveries_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_delivery_review_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_margin_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_margins_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_materials_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_photos_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_by_method_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_permissions_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_production_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_proof_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_proofs_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_quote_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_refunds_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_reports_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_review_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_settings_edit_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_settings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_slot_settings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_staff_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_status_guide_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_task_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_tasks_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_team_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_warranties_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_add_manufacturer_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_add_material_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_colors_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_customer_view_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturer_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturers_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_material_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_materials_screen.dart';
import 'package:omran_staff/directions/d1_queue/staff_gallery_screen.dart';
import 'package:omran_staff/directions/d1_queue/staff_photo_viewer_screen.dart';

import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  final screens = <String, Widget>{
    'd1_m_task_detail': const D1ManagerTaskDetailScreen(),
    'd1_m_order_photos': const D1ManagerOrderPhotosScreen(),
    'd1_m_order_materials': const D1ManagerOrderMaterialsScreen(),
    'd1_m_booking_detail': const D1ManagerBookingDetailScreen(),
    'd1_m_bookings_calendar': const D1ManagerBookingsCalendarScreen(),
    'd1_m_slot_settings': const D1ManagerSlotSettingsScreen(),
    'd1_m_complaint': const D1ManagerComplaintScreen(),
    'd1_m_proof': const D1ManagerProofScreen(),
    'd1_r_material': const D1ResourcesMaterialScreen(),
    'd1_r_manufacturer': const D1ResourcesManufacturerScreen(),
    'd1_r_add_material': const D1ResourcesAddMaterialScreen(),
    'd1_r_add_manufacturer': const D1ResourcesAddManufacturerScreen(),
    'd1_r_customer_view': const D1ResourcesCustomerViewScreen(),
    'd1_customer_order_view': const D1CustomerOrderViewScreen(),
    'd1_quote_builder': const D1QuoteBuilderScreen(orderId: 'r-1'),
    'd1_staff_gallery': const D1StaffGalleryScreen(orderId: 'r-1'),
    'd1_staff_photo_viewer': const D1PhotoViewerScreen(orderId: 'r-1'),
    'd1_contract': const D1ContractScreen(orderId: 'r-1'),
    'd1_delivery': const D1DeliveryScreen(orderId: 'r-1'),
    'd1_payments': const D1PaymentsScreen(orderId: 'r-1'),
    'd1_stages': const D1StagesScreen(orderId: 'r-1'),
    'd1_review': const D1ReviewScreen(orderId: 'r-1'),
    'd1_review_replies': const D1ReviewRepliesScreen(orderId: 'r-1'),
    'd1_status_change': const D1StatusChangeScreen(orderId: 'r-1'),
    'd1_customer': const D1CustomerScreen(orderId: 'r-1'),
    'd1_unit': const D1UnitScreen(orderId: 'r-1', unitId: 'u-1'),
    'd1_unit_specs': const D1UnitSpecsScreen(orderId: 'r-1', unitId: 'u-1'),
    'd1_production_orders': const D1ProductionOrdersScreen(),
    'd1_production_order': const D1ProductionOrderScreen(orderId: 'r-1'),
    'd1_production_stages': const D1ProductionStagesScreen(orderId: 'r-1'),
    'd1_production_record': const D1ProductionRecordStageScreen(orderId: 'r-1'),
    'd1_production_delay': const D1ProductionDelayScreen(orderId: 'r-1'),
    'd1_production_remake': const D1ProductionRemakeScreen(orderId: 'r-1'),
    'd1_production_notifications': const D1ProductionNotificationsScreen(),
    'd1_production_offline': const D1ProductionOfflineScreen(),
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
    'd1_m_order_detail': const D1ManagerOrderDetailScreen(),
    'd1_m_quote_detail': const D1ManagerQuoteDetailScreen(),
    'd1_m_margin_detail': const D1ManagerMarginDetailScreen(),
    'd1_m_review': const D1ManagerReviewScreen(),
    'd1_m_contract': const D1ManagerContractScreen(),
    'd1_m_delivered': const D1ManagerDeliveredScreen(),
    'd1_m_delivery_review': const D1ManagerDeliveryReviewScreen(),
    'd1_m_production': const D1ManagerProductionScreen(),
    'd1_m_reports': const D1ManagerReportsScreen(),
    'd1_m_settings': const D1ManagerSettingsScreen(),
    'd1_r_materials': const D1ResourcesMaterialsScreen(),
    'd1_r_manufacturers': const D1ResourcesManufacturersScreen(),
    'd1_r_colors': const D1ResourcesColorsScreen(),
    'd1_login': const D1LoginScreen(),
    'd1_account': const D1AccountScreen(),
    'd1_maintenance': const D1MaintenanceScreen(),
    'd1_force_update': const D1ForceUpdateScreen(),
    'd1_notifications': const D1NotificationsScreen(),
    'd1_m_conversations': const D1ManagerConversationsScreen(),
    'd1_m_complaints': const D1ManagerComplaintsScreen(),
    'd1_m_permissions': const D1ManagerPermissionsScreen(),
    'd1_m_create_staff': const D1ManagerCreateStaffScreen(),
    'd1_m_staff_detail': const D1ManagerStaffDetailScreen(),
    'd1_m_settings_edit': const D1ManagerSettingsEditScreen(),
    'd1_m_by_method': const D1ManagerPaymentsByMethodScreen(),
    'd1_m_status_guide': const D1ManagerStatusGuideScreen(),
    'd1_e_new_orders': const D1NewOrdersScreen(),
    'd1_e_money': const D1EmployeeMoneyScreen(),
    'd1_e_tasks': const D1EmployeeTasksScreen(),
    'd1_e_verification': const D1VerificationScreen(),
    'd1_e_conversations': const D1ConversationsScreen(),
    'd1_e_complaints': const D1ComplaintsScreen(),
    'd1_e_review_sent': const D1ReviewSentScreen(),
    'd1_e_intake': const D1IntakeScreen(orderId: 'r-1'),
    'd1_e_preview': const D1PreviewScreen(orderId: 'r-1'),
    'd1_e_chat': const D1ChatScreen(orderId: 'r-1'),
    'd1_e_photo_notes': const D1PhotoNotesScreen(orderId: 'r-1'),
  };

  for (final e in screens.entries) {
    testWidgets('عربي: ${e.key}', (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      // قيم الصفوف المعلّمة ltr (اسم مستخدم/إيميل/كود/رقم طلب) داتا مش نص
      // واجهة — العربي مش بيتكتب فيها، فمش بتتحسب «نص إنجليزي».
      final ltrValues = <String>{
        for (final r in tester.widgetList<D1Row>(find.byType(D1Row)))
          if (r.ltr) r.value.trim(),
      };
      final bad = <String>[];
      for (final w in tester.widgetList<Text>(find.byType(Text))) {
        final t = w.data ?? w.textSpan?.toPlainText() ?? '';
        if (t.trim().isEmpty) continue;
        if (RegExp(r'\d{4}-\d{2}-\d{2}').hasMatch(t)) bad.add('تاريخ ISO: $t');
        if (RegExp(r'\b(open|pending|approved|rejected|confirmed|draft|sent|accepted|delivered|paid|unpaid|cancelled|in_production|under_review|completed)\b').hasMatch(t)) {
          bad.add('حالة إنجليزية: $t');
        }
        // نص لاتيني خالص من غير أرقام/رموز = قيمة إنجليزية مترجمة ناقصة.
        // أسماء الخامات العالمية (MDF, PVC...) بتتكتب لاتيني في العربي نفسه.
        const allowed = {'MDF', 'HDF', 'PVC', 'UV'};
        final latinOnly = RegExp(r'^[A-Za-z _-]+$').hasMatch(t.trim());
        if (latinOnly &&
            t.trim().length > 2 &&
            !allowed.contains(t.trim()) &&
            !ltrValues.contains(t.trim())) {
          bad.add('نص إنجليزي: $t');
        }
      }
      expect(bad, isEmpty, reason: '${e.key}: $bad');
    });
  }
}

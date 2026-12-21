// اتجاه ١ — الدفعة ١٠: مدير متبقي + موارد + عرض العميل (١٤).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/customer_order_view_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_booking_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_bookings_calendar_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_complaint_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_materials_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_photos_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_proof_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_slot_settings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_task_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_add_manufacturer_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_add_material_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_customer_view_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturer_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_material_screen.dart';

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
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

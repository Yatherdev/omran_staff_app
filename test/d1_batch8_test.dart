// اتجاه ١ — الدفعة ٨: شاشات مدير متبقية (٨).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_complaints_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_conversations_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_create_staff_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_by_method_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_permissions_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_settings_edit_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_staff_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_status_guide_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  final screens = <String, Widget>{
    'd1_m_conversations': const D1ManagerConversationsScreen(),
    'd1_m_complaints': const D1ManagerComplaintsScreen(),
    'd1_m_permissions': const D1ManagerPermissionsScreen(),
    'd1_m_create_staff': const D1ManagerCreateStaffScreen(),
    'd1_m_staff_detail': const D1ManagerStaffDetailScreen(),
    'd1_m_settings_edit': const D1ManagerSettingsEditScreen(),
    'd1_m_by_method': const D1ManagerPaymentsByMethodScreen(),
    'd1_m_status_guide': const D1ManagerStatusGuideScreen(),
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

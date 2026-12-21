// اتجاه ١ — الدفعة ٥: شاشات المدير التفصيلية (١٠).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_contract_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_delivered_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_delivery_review_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_margin_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_production_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_quote_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_reports_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_review_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_settings_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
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
  };

  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value,
          overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

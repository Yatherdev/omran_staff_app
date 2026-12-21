// اتجاه ١ — الدفعة التانية: العقد، التسليم، الفلوس، المراحل، المراجعة،
// ردود العميل، تغيير الحالة، العميل، الوحدة، مواصفاتها.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_contract_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_customer_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_delivery_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_review_replies_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_review_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_stages_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_status_change_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_unit_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_unit_specs_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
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
  };

  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(tester, entry.value,
          overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, entry.key, dir: 'goldens_d1');
    });
  }
}

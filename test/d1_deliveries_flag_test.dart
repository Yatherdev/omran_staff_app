import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/manager_deliveries_screen.dart';
import 'support/staff_harness.dart';

void main() {
  setUpAll(() async { await loadStaffFonts(); await loadIconFont(); });
  testWidgets('التسليم المستني مراجعة عليه علامة', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerDeliveriesScreen(),
        overrides: sampleOverrides(), size: phoneSize);
    expect(find.text('مستني مراجعة'), findsWidgets);
  });
}

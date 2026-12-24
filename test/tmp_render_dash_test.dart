import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_customer_package_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_order_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  testWidgets('package wide', (tester) async {
    await pumpStaffScreen(tester, const D1CustomerPackageScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: const Size(1024, 768));
    await expectStaffGolden(tester, 'p3_1024', dir: 'render_tmp');
  });
  testWidgets('order wide', (tester) async {
    await pumpStaffScreen(tester, const D1OrderScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: const Size(1024, 768));
    await expectStaffGolden(tester, 'o17_1024', dir: 'render_tmp');
  });
  testWidgets('package phone', (tester) async {
    await pumpStaffScreen(tester, const D1CustomerPackageScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: phoneSize);
    await expectStaffGolden(tester, 'p3_390', dir: 'render_tmp');
  });
}

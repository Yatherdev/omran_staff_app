import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  testWidgets('queue wide', (tester) async {
    await pumpStaffScreen(tester, const D1QueueScreen(),
        overrides: sampleOverrides(), size: const Size(1024, 768));
    await expectStaffGolden(tester, 'q13_1024', dir: 'render_tmp');
  });
  testWidgets('queue phone', (tester) async {
    await pumpStaffScreen(tester, const D1QueueScreen(),
        overrides: sampleOverrides(), size: phoneSize);
    await expectStaffGolden(tester, 'q13_390', dir: 'render_tmp');
  });
}

// اتجاه ١ — الدفعة ١١: آخر ٣ شاشات (تسعير، جاليري، عارض صورة).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/employee_quote_builder_screen.dart';
import 'package:omran_staff/directions/d1_queue/staff_gallery_screen.dart';
import 'package:omran_staff/directions/d1_queue/staff_photo_viewer_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  final screens = <String, Widget>{
    'd1_quote_builder': const D1QuoteBuilderScreen(orderId: 'r-1'),
    'd1_staff_gallery': const D1StaffGalleryScreen(orderId: 'r-1'),
    'd1_staff_photo_viewer': const D1PhotoViewerScreen(orderId: 'r-1'),
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

// اتجاه ١ — الدفعة ٦: الموارد (٣).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/resources_colors_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturers_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_materials_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  final screens = <String, Widget>{
    'd1_r_materials': const D1ResourcesMaterialsScreen(),
    'd1_r_manufacturers': const D1ResourcesManufacturersScreen(),
    'd1_r_colors': const D1ResourcesColorsScreen(),
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

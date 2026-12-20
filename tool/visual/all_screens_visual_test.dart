import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/screen_catalog.dart';
import '../../test/support/staff_harness.dart';

/// كل شاشات التطبيق كصور، للمراجعة البصرية:
///   flutter test tool/visual/all_screens_visual_test.dart --update-goldens
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = staffScreenCatalog();

  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(
        tester,
        entry.value,
        overrides: sampleOverrides(),
        size: tabletSize,
      );
      await expectStaffGolden(tester, entry.key, dir: 'goldens_all');
    });
  }
}

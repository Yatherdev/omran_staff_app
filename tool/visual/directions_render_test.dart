import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/staff_harness.dart';
import 'ui_directions.dart';

/// Renders the five dashboard directions as PNGs for review.
/// Run with:
///   flutter test tool/visual/directions_render_test.dart --update-goldens
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final directions = <String, Widget>{
    'd1_dense': const DirectionDense(),
    'd2_cards': const DirectionCards(),
    'd3_board': const DirectionBoard(),
    'd4_inbox': const DirectionInbox(),
    'd5_numbers': const DirectionNumbers(),
  };

  for (final entry in directions.entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(
        tester,
        entry.value,
        overrides: sampleOverrides(),
        size: tabletSize,
      );
      // capture first: a mockup is still useful with a stripe on it
      await expectStaffGolden(tester, entry.key, dir: 'directions');
      expect(tester.takeException(), isNull);
    });
  }
}

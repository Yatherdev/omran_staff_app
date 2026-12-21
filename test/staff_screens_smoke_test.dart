import 'package:flutter_test/flutter_test.dart';

import 'support/screen_catalog.dart';
import 'support/staff_harness.dart';

/// Every screen in the app, rendered with sample data and with empty data.
///
/// The rule this test enforces: no screen throws while building. A red
/// screen in debug is a failed build, so an empty list, a missing key or a
/// failed read must land on the screen's own empty/error state instead.
void main() {
  setUpAll(loadStaffFonts);

  final screens = staffScreenCatalog();

  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders with data', (tester) async {
      await pumpStaffScreen(tester, entry.value,
          overrides: sampleOverrides(), size: phoneSize);
      expect(tester.takeException(), isNull, reason: '${entry.key} (data)');
    });

    testWidgets('${entry.key} renders empty', (tester) async {
      await pumpStaffScreen(tester, entry.value,
          overrides: sampleOverrides(empty: true), size: phoneSize);
      expect(tester.takeException(), isNull, reason: '${entry.key} (empty)');
    });
  }
}

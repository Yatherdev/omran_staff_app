import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// حارس: مفيش شاشة تطبع «null» أو «NaN» جوه نص.
import 'support/screen_catalog.dart';
import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  for (final entry in staffScreenCatalog().entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(tester, entry.value,
          overrides: sampleOverrides(), size: tabletSize);
      final bad = <String>[];
      for (final e in find.byType(Text).evaluate()) {
        final d = (e.widget as Text).data ?? '';
        final low = d.toLowerCase();
        if (low.contains('null') ||
            low.contains('nan') ||
            low.contains('instance of') ||
            low.contains('[object') ||
            low.contains('undefined')) {
          bad.add(d);
        }
      }
      expect(bad, isEmpty, reason: 'نص فيه null/NaN على الشاشة');
    });
  }
}

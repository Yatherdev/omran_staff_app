// حارس التخطيط: بيمشي على كل شاشة ويتأكد إن الشريط السفلي مش واخد الشاشة
// والجسم مش ارتفاعه صفر. ده اللي كان بيخلي شاشة الوحدة فاضية.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/screen_catalog.dart';
import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  for (final entry in staffScreenCatalog().entries) {
    for (final size in {'موبايل': phoneSize, 'تابلت': tabletSize}.entries) {
      testWidgets('${entry.key} · ${size.key}', (tester) async {
        await pumpStaffScreen(tester, entry.value,
            overrides: sampleOverrides(), size: size.value);

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        final screenHeight = size.value.height;
        final body = scaffold.body!;
        final bodyRect = tester.getRect(find.byWidget(body));
        expect(
          bodyRect.height,
          greaterThan(screenHeight * 0.4),
          reason: 'جسم الشاشة ارتفاعه ${bodyRect.height} من $screenHeight',
        );

        final bar = scaffold.bottomNavigationBar;
        if (bar != null) {
          final barRect = tester.getRect(find.byWidget(bar));
          expect(
            barRect.height,
            lessThan(screenHeight * 0.3),
            reason: 'الشريط السفلي ارتفاعه ${barRect.height} من $screenHeight',
          );
          expect(
            barRect.top,
            greaterThan(screenHeight * 0.6),
            reason: 'الشريط السفلي بيبدأ عند ${barRect.top} من $screenHeight',
          );
        }
      });
    }
  }
}

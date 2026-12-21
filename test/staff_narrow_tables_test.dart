// على الموبايل الضيق الجداول بتتسحب بالعرض بدل ما تقطع الأرقام.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/screen_catalog.dart';
import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  const narrow = Size(360, 800);

  for (final name in ['manager_orders', 'production_orders']) {
    testWidgets('$name على ٣٦٠ بكسل', (tester) async {
      await pumpStaffScreen(tester, staffScreenCatalog()[name]!,
          overrides: sampleOverrides(), size: narrow);

      // الجدول بقى جوه سكرول أفقي.
      final horizontal = find.byWidgetPredicate(
        (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      expect(horizontal, findsWidgets, reason: 'مفيش سحب أفقي للجدول');

      // ومفيش نص بيتقطع بنقط.
      var cut = 0;
      for (final e in find.byType(RichText).evaluate()) {
        final rp = e.renderObject;
        if (rp is RenderParagraph && rp.didExceedMaxLines) cut++;
      }
      expect(cut, 0, reason: '$cut نص بيتقطع بنقط على شاشة ٣٦٠');
    });
  }

  testWidgets('التابلت مااتغيرش: الجدول مش متحدد بعرض ثابت', (tester) async {
    await pumpStaffScreen(tester, staffScreenCatalog()['manager_orders']!,
        overrides: sampleOverrides(), size: tabletSize);
    final fixed = find.byWidgetPredicate(
      (w) => w is SizedBox && w.width == 430,
    );
    expect(fixed, findsNothing, reason: 'الجدول اتحشر في ٤٣٠ على التابلت');
  });
}

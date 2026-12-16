import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/presentation/staff/staff_gallery.dart';
import 'package:omran_staff/core/theme/theme.dart';

Widget _app(Size size) {
  return MaterialApp(
    theme: buildStaffTheme(const Sizes(width: 412, height: 844, scale: 1, textScale: 1)),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: MediaQuery(
        data: MediaQueryData(size: size),
        child: const SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: StaffGalleryScreen(),
        ),
      ),
    ),
  );
}

void main() {
  for (final size in [
    const Size(360, 844),
    const Size(390, 844),
    const Size(1024, 844),
  ]) {
    testWidgets('staff gallery renders at ${size.width}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(size));
      await tester.pumpAndSettle();
      expect(find.byType(StaffGalleryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/presentation/staff/employee/employee_photo_notes_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

void main() {
  const boxWidth = 400.0;
  const boxHeight = 300.0;

  Widget wrap(Widget child, {Key? boundaryKey}) {
    final content = Directionality(
      // واجهة عربي: لو الحساب بيقرا الاتجاه، الدبوس بيتقلب هنا.
      textDirection: TextDirection.rtl,
      child: Center(
        child: SizedBox(width: boxWidth, height: boxHeight, child: child),
      ),
    );
    return MaterialApp(
      theme: buildStaffTheme(
        const Sizes(width: 412, height: 900, scale: 1, textScale: 1),
      ),
      home: Scaffold(
        body: boundaryKey == null
            ? content
            : RepaintBoundary(key: boundaryKey, child: content),
      ),
    );
  }

  UnitPin pinAt(double x, double y) => UnitPin(
        id: 'p1',
        x: x,
        y: y,
        text: 'خط في الحيطة',
        authorName: 'أحمد',
        createdAt: DateTime(2026, 12, 20),
        sent: false,
      );

  testWidgets('الضغط عند ٢٠٪ من اليمين بيتسجل ٠٫٨ من الشمال',
      (tester) async {
    double? tx;
    double? ty;
    await tester.pumpWidget(wrap(PhotoWithPins(
      url: '',
      pins: const [],
      placing: true,
      onAddPin: () {},
      onTapPoint: (x, y) {
        tx = x;
        ty = y;
      },
    )));
    await tester.pump();

    final box = tester.getRect(find.byType(PhotoWithPins));
    // ٢٠٪ من الحرف اليمين = ٨٠٪ من الشمال في واجهة RTL.
    await tester.tapAt(Offset(box.left + box.width * 0.8, box.top + box.height * 0.5));
    await tester.pump();

    expect(tx, isNotNull);
    expect(tx!, closeTo(0.8, 0.02));
    expect(ty!, closeTo(0.5, 0.02));
  });

  testWidgets('الدبوس المحفوظ بيرجع في نفس المكان (٨٠٪ من الشمال)',
      (tester) async {
    await tester.pumpWidget(wrap(PhotoWithPins(
      url: '',
      pins: [pinAt(0.8, 0.5)],
      placing: false,
      onAddPin: () {},
      onTapPoint: (_, __) {},
    )));
    await tester.pump();

    final box = tester.getRect(find.byType(PhotoWithPins));
    final dot = tester.getCenter(find.byType(PinDot));

    expect(dot.dx, closeTo(box.left + box.width * 0.8, 1.0));
    expect(dot.dy, closeTo(box.top + box.height * 0.5, 1.0));
    // ومش عند ٢٠٪ من الشمال (المكان المعكوس).
    expect((dot.dx - (box.left + box.width * 0.2)).abs(), greaterThan(10));
  });

  testWidgets('لقطة: دبوسين على ٨٠٪ و٢٠٪ من الشمال', (tester) async {
    await tester.pumpWidget(wrap(PhotoWithPins(
      url: '',
      pins: [pinAt(0.8, 0.3), pinAt(0.2, 0.7)],
      placing: false,
      onAddPin: () {},
      onTapPoint: (_, __) {},
    )));
    await tester.pump();
    await expectLater(find.byType(PhotoWithPins),
        matchesGoldenFile('goldens/pin_rtl.png'));
  });
}

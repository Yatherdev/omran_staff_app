// شيت مراجعة المدير: الإذن والسبب بياخدوا من الموظف قبل ما الطلب يتبعت.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_delivery_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('شيت مراجعة المدير بيطلب الإذن والسبب', (tester) async {
    tester.view.physicalSize = const Size(1238, 928);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'IBMPlexSansArabic'),
      home: Scaffold(
        body: D1UnpaidReviewSheet(
          outstanding: 50400,
          managers: const [
            {'profile_id': 'p-1', 'name': 'أحمد ياسر', 'roles': ['owner']},
            {'profile_id': 'p-2', 'name': 'مها فؤاد', 'roles': ['management']},
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // الزرار مقفول لحد ما الإذن والسبب يتحطوا.
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    expect(find.text('مراجعة المدير — الباقي ٥٠,٤٠٠\u00A0ج.م'), findsOneWidget);
    expect(find.text('الإذن من'), findsOneWidget);
    expect(find.text('سبب التسليم قبل التحصيل'), findsOneWidget);

    await expectLater(
      find.byType(D1UnpaidReviewSheet),
      matchesGoldenFile('goldens_d1/d1_unpaid_review.png'),
    );
  });
}

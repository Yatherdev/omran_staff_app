// المراحل بقت ٣ (قرار أحمد): قيد التصنيع ← التشطيب ← التسليم.
// والترتيب من المفاتيح مش من `position`، والنجار بيختار أي مرحلة.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/presentation/staff/production/production_stages_screen.dart';
import 'package:omran_staff/presentation/staff/staff_labels.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  test('رتبة المراحل التلاتة', () {
    expect(stageRankAr('manufacturing'), 0);
    expect(stageRankAr('finishing'), 1);
    expect(stageRankAr('handover'), 2);
    // المشالين بقوا مفاتيح غريبة.
    expect(stageRankAr('in_workshop'), 99);
    expect(stageRankAr('assembly'), 99);
  });

  testWidgets('شاشة المراحل بتبدأ بقيد التصنيع وتنتهي بالتسليم', (tester) async {
    await pumpStaffScreen(tester, const ProductionStagesScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: phoneSize);

    final first = tester.getTopLeft(find.text('قيد التصنيع').first).dy;
    final last = tester.getTopLeft(find.text('التسليم').first).dy;
    expect(first, lessThan(last));
    // المشالين مش موجودين خالص.
    expect(find.text('في الورشة'), findsNothing);
    expect(find.text('التجميع'), findsNothing);
  });

  testWidgets('النجار بيختار أي مرحلة، والافتراضي أول واحدة لسه ما اتسجلتش',
      (tester) async {
    await pumpStaffScreen(tester, const ProductionStagesScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: phoneSize);

    // الـfixture فيه «قيد التصنيع» مسجلة، فالأول المتاح «التشطيب».
    expect(find.text('سجّل التشطيب'), findsOneWidget);

    // ويقدر يختار «التسليم» قبلها — الترتيب مش إجباري.
    await tester.tap(find.text('التسليم').last);
    await tester.pump();
    expect(find.text('سجّل التسليم'), findsOneWidget);
  });

  testWidgets('لقطة شاشة المراحل', (tester) async {
    await pumpStaffScreen(tester, const ProductionStagesScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: tabletSize);
    await expectStaffGolden(tester, 'p_stages_order');
  });
}

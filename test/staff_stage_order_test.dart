// عطل أحمد: «المراحل ماشية بالعكس». الترتيب لازم يكون من الورشة للتسليم،
// وميتعتمدش على عمود position لأنه ممكن يكون معكوس في الداتا.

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

  test('رتبة المراحل من المفاتيح', () {
    expect(stageRankAr('in_workshop'), 0);
    expect(stageRankAr('handover'), 4);
    expect(stageRankAr('nonsense'), 99);
  });

  testWidgets('شاشة المراحل بتبدأ بالورشة وتنتهي بالتسليم', (tester) async {
    await pumpStaffScreen(tester, const ProductionStagesScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: phoneSize);

    final workshop = tester.getTopLeft(find.text('في الورشة')).dy;
    final handover = tester.getTopLeft(find.text('التسليم')).dy;
    expect(workshop, lessThan(handover),
        reason: 'في الورشة لازم تكون فوق التسليم');
  });

  testWidgets('لقطة شاشة المراحل بعد الإصلاح', (tester) async {
    await pumpStaffScreen(tester, const ProductionStagesScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: tabletSize);
    await expectStaffGolden(tester, 'p_stages_order');
  });
}

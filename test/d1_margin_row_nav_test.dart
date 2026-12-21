// اتجاه ١ — ضغطة صف الهامش بتفتح هوامش البنود، مش توست.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';
import 'package:omran_staff/directions/d1_queue/manager_margin_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_margins_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('صف الهامش بيفتح هوامش البنود', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerMarginsScreen(),
        overrides: sampleOverrides(), size: tabletSize);

    final rows = find.byType(D1RowCard);
    expect(rows, findsWidgets, reason: 'لازم يكون فيه صف عرض واحد على الأقل');

    await tester.tap(rows.first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ManagerMarginDetailScreen), findsOneWidget);
  });
}

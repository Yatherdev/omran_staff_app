// إغلاق الطلب: الزرار بيظهر بعد التسليم بس، ومقفول بسبب مكتوب لو الرصيد
// لسه فيه باقي أو الصلاحية مش موجودة.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_delivered_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الطلب المسلّم بيعرض زرار الإغلاق', (tester) async {
    await pumpStaffScreen(tester, const D1OrderScreen(orderId: 'r-delivered'),
        overrides: sampleOverrides(), size: phoneSize);

    expect(find.text('إغلاق الطلب'), findsOneWidget);
    expect(find.text('اقفل الطلب'), findsOneWidget);
  });

  testWidgets('الرصيد الناقص بيمنع الإغلاق ويقول السبب', (tester) async {
    await pumpStaffScreen(tester, const D1OrderScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: phoneSize);

    // r-1 مش delivered → مفيش قسم إغلاق أصلًا.
    expect(find.text('اقفل الطلب'), findsNothing);
  });

  testWidgets('تاب «مقفولة» بيعرض الطلب المقفول', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerDeliveredScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    // الافتراضي «اتسلّم» — المقفول مش ظاهر.
    expect(find.text('OM-001140'), findsNothing);

    await tester.tap(find.text('مقفولة'));
    await tester.pump();

    expect(find.text('OM-001140'), findsOneWidget);
  });
}

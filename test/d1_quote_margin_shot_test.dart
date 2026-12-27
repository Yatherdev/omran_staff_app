// الهامش في شاشة عرض السعر: بيتفتح بمفتاح view_margin بس.
//
// الريندرز: مع الصلاحية (بيبان الهامش الحقيقي) وبدونها (النص المقفول)،
// على الموبايل والتابلت.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  // عرض واحد للطلب: الشاشة بتفتحه على طول، فالهامش بيظهر لصاحب الصلاحية.
  const singleQuote = QuoteBuilderData(
    requestId: 'r-1',
    orderNumber: 'OM-001149',
    customerName: 'منى عبد الرحمن',
    rooms: [],
    quotes: [
      QuoteSummary(
        quoteId: 'q-1',
        roomName: 'الصالة',
        status: 'sent',
        offerNumber: 'OF-1042',
        total: 60000,
        versionId: 'v-1',
      ),
    ],
  );

  final withMargin = staffSessionOf(
    permissions: {'view_margin', 'issue_quote'},
  );
  final withoutMargin = staffSessionOf(permissions: {'issue_quote'});

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('الهامش بيبان لصاحب view_margin — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1QuoteScreen(orderId: 'r-1'),
        size: size,
        overrides: [
          ...sampleOverrides(session: withMargin),
          quoteBuilderProvider.overrideWith((ref, id) async => singleQuote),
        ],
      );
      await tester.dragUntilVisible(
        find.text('إجمالي الهامش'),
        find.byType(Scrollable).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(find.text('هامش العرض'), findsWidgets);
      expect(find.text('إجمالي الهامش'), findsWidgets);
      expect(
        find.text('مش ظاهر للموظف — يحتاج صلاحية عرض سعر الشراء'),
        findsNothing,
      );
      await expectStaffGolden(
        tester,
        'd1_quote_margin_$name',
        dir: 'goldens_d1',
      );
    });

    testWidgets('الهامش مقفول لغير صاحب الصلاحية — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1QuoteScreen(orderId: 'r-1'),
        size: size,
        overrides: sampleOverrides(session: withoutMargin),
      );
      await tester.dragUntilVisible(
        find.text('مش ظاهر للموظف — يحتاج صلاحية عرض سعر الشراء'),
        find.byType(Scrollable).first,
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('مش ظاهر للموظف — يحتاج صلاحية عرض سعر الشراء'),
        findsWidgets,
      );
      expect(find.text('إجمالي الهامش'), findsNothing);
      await expectStaffGolden(
        tester,
        'd1_quote_margin_locked_$name',
        dir: 'goldens_d1',
      );
    });
  }
}

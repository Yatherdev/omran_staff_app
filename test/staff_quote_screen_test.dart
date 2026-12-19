import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/presentation/staff/employee/employee_quote_builder_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_quote_editor_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

QuoteDraft _draft({List<Map<String, dynamic>> items = const []}) => QuoteDraft(
      versionId: 'v1',
      status: 'draft',
      validUntil: '',
      items: items,
      warrantyMonths: 24,
      depositPercent: 40,
    );

Widget _app(Override override) => ProviderScope(
      overrides: [override],
      child: MaterialApp(
        theme: buildStaffTheme(
            const Sizes(width: 412, height: 2000, scale: 1, textScale: 1)),
        home: const MediaQuery(
          data: MediaQueryData(size: Size(412, 2000)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: EmployeeQuoteEditorScreen(orderId: 'o1'),
          ),
        ),
      ),
    );

void main() {
  group('شاشة كتابة السعر', () {
    testWidgets('لو قراءة العرض فشلت بتقول السبب ومفيش شاشة حمرا',
        (tester) async {
      await tester.pumpWidget(_app(
        employeeQuoteProvider('o1').overrideWith(
          (ref) async => throw Exception('boom'),
        ),
      ));
      await tester.pumpAndSettle();

      // مفيش استثناء طالع من غير معالجة.
      expect(tester.takeException(), isNull);
      expect(find.text('حصلت مشكلة'), findsOneWidget);
      expect(find.textContaining('مش هينفع تبعت العرض'), findsNothing);
    });

    testWidgets('ببنود موجودة الشاشة بتعرضها وتجمع الإجمالي', (tester) async {
      await tester.pumpWidget(_app(
        employeeQuoteProvider('o1').overrideWith((ref) async => _draft(items: [
              {'kind': 'material', 'title': 'خشب MDF', 'qty': 2, 'unit_price': 1500},
            ])),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('خشب MDF'), findsWidgets);
      expect(find.textContaining('٣٬٠٠٠'), findsWidgets);
    });

    testWidgets('خامة من غير سعر بتوقف الإرسال برسالة', (tester) async {
      await tester.pumpWidget(_app(
        employeeQuoteProvider('o1').overrideWith((ref) async => _draft(items: [
              {'kind': 'material', 'title': 'رخام', 'qty': 1, 'unit_price': 0},
            ])),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('من غير سعر'), findsWidgets);
      expect(find.text('سعر ناقص'), findsOneWidget);
    });
  });

  group('صلاحية العرض', () {
    test('تاريخ الداتابيز بيتكتب سنة-شهر-يوم', () {
      expect(isoDateOnly(DateTime(2027, 1, 5)), '2027-01-05');
      expect(isoDateOnly(DateTime(2027, 12, 31)), '2027-12-31');
    });

    testWidgets('المحرر بيعرض «صالح حتى» بالتاريخ المحفوظ', (tester) async {
      final draft = QuoteDraftData(
        quoteId: 'q1',
        roomName: 'الصالة',
        versionId: 'v1',
        status: 'draft',
        offerNumber: 'OF-1',
        items: const [],
        materials: const [],
        paymentTerms: '٤٠ / ٦٠',
        warrantyTerms: '٥ سنوات',
        executionPeriod: '٤٥ يوم',
        exclusions: '',
        pricingConfidence: 'confirmed',
        depositPercent: 40,
        validUntil: '2027-01-15',
        total: 0,
      );
      await tester.pumpWidget(ProviderScope(
        overrides: [
          quoteDraftProvider('q1').overrideWith((ref) async => draft),
        ],
        child: MaterialApp(
          theme: buildStaffTheme(
              const Sizes(width: 412, height: 2400, scale: 1, textScale: 1)),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(412, 2400)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: EmployeeQuoteBuilderScreen(orderId: 'o1', quoteId: 'q1'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('صالح حتى'), findsOneWidget);
      expect(find.text('2027-01-15'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

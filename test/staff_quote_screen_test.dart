import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_editor.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

void main() {
  QuoteDraftData draft({List<Map<String, dynamic>> items = const []}) =>
      QuoteDraftData(
        quoteId: 'q1',
        roomName: 'الصالة',
        versionId: 'v1',
        status: 'draft',
        offerNumber: 'OF-1',
        items: [
          for (final i in items)
            QuoteDraftItem(
              title: i['title'] as String? ?? '',
              kind: i['kind'] as String? ?? 'unit',
              pricingMethod: '',
              basisLine: '',
              qty: (i['qty'] as num?)?.toDouble() ?? 1,
              unit: i['unit'] as String? ?? '',
              unitPrice: (i['unit_price'] as num?)?.toDouble() ?? 0,
              storeys: 1,
            ),
        ],
        materials: const [],
        paymentTerms: '',
        warrantyTerms: '',
        executionPeriod: '',
        exclusions: '',
        pricingConfidence: 'confirmed',
        depositPercent: 40,
        validUntil: '',
        total: 0,
      );

  final session = StaffSession(
    userId: 'u1',
    fullName: 'موظف',
    email: 'e@x.y',
    employeeCode: 'E1',
    roles: const ['expert'],
    area: 'employee',
    permissions: const {'issue_quote'},
  );

  Widget builder(Override override) => ProviderScope(
        overrides: [
          staffSessionProvider.overrideWith((ref) async => session),
          override,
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
      );

  group('محرر العرض', () {
    testWidgets('لو قراءة العرض فشلت بتقول السبب ومفيش تحميل للأبد',
        (tester) async {
      await tester.pumpWidget(builder(
        quoteDraftProvider('q1').overrideWith(
          (ref) async => throw Exception('boom'),
        ),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('حصلت مشكلة'), findsOneWidget);
    });

    testWidgets('بند من غير سعر بيمنع الإرسال ويقول أنهي بند', (tester) async {
      await tester.pumpWidget(builder(
        quoteDraftProvider('q1').overrideWith((ref) async => draft(items: [
              {'title': 'رخام', 'qty': 1, 'unit_price': 0},
            ])),
      ));
      await tester.pumpAndSettle();

      expect(find.text('سعر ناقص'), findsOneWidget);
      expect(find.textContaining('رخام'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('التلات خانات الرقمية ظاهرة ومتملية من العرض',
        (tester) async {
      await tester.pumpWidget(builder(
        quoteDraftProvider('q1').overrideWith((ref) async => QuoteDraftData(
              quoteId: 'q1',
              roomName: 'الصالة',
              versionId: 'v1',
              status: 'draft',
              offerNumber: 'OF-1',
              items: const [],
              materials: const [],
              paymentTerms: '٤٠/٣٠/٣٠',
              warrantyTerms: '٥ سنوات هيكل',
              executionPeriod: '٤٥ يوم',
              exclusions: '',
              pricingConfidence: 'confirmed',
              depositPercent: 40,
              validUntil: '',
              total: 0,
              leadDays: 45,
              warrantyMonths: 24,
              replacementDays: 14,
            )),
      ));
      await tester.pumpAndSettle();

      expect(find.text('مدة التنفيذ (أيام)'), findsOneWidget);
      expect(find.text('الضمان (شهور)'), findsOneWidget);
      expect(find.text('مدة الاستبدال (أيام)'), findsOneWidget);
      // مدة التنفيذ بقت حقل واحد رقمي — النص بيتولّد منه.
      expect(find.text('مدة التنفيذ'), findsNothing);
      expect(find.text('الضمان'), findsOneWidget);
      // «الدفعات» النصي اتشال من المحرر: مش بيطبع في ورقة العميل،
      // والدفعات بتتحسب من نسبة المقدم.
      expect(find.text('الدفعات'), findsNothing);
    });

    testWidgets('ضمان بره المدى بيمنع الحفظ ويقول السبب', (tester) async {
      await tester.pumpWidget(builder(
        quoteDraftProvider('q1').overrideWith((ref) async => QuoteDraftData(
              quoteId: 'q1',
              roomName: 'الصالة',
              versionId: 'v1',
              status: 'draft',
              offerNumber: 'OF-1',
              items: const [],
              materials: const [],
              paymentTerms: '',
              warrantyTerms: '',
              executionPeriod: '',
              exclusions: '',
              pricingConfidence: 'confirmed',
              depositPercent: 40,
              validUntil: '',
              total: 0,
              leadDays: 45,
              warrantyMonths: 3,
              replacementDays: 14,
            )),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('حفظ المسودة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('من ٦ لـ٦٠ شهر'), findsWidgets);
    });

    testWidgets('بند بسعر مايمنعش الإرسال', (tester) async {
      await tester.pumpWidget(builder(
        quoteDraftProvider('q1').overrideWith((ref) async => draft(items: [
              {'title': 'خشب MDF', 'qty': 2, 'unit_price': 1500},
            ])),
      ));
      await tester.pumpAndSettle();

      expect(find.text('ابعت العرض للعميل'), findsOneWidget);
      expect(find.text('سعر ناقص'), findsNothing);
      expect(tester.takeException(), isNull);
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
      // الخانة بتعرض التاريخ بالعربي؛ القيمة اللي بتتحفظ فضلت ISO.
      expect(find.text(formatDateArOr('2027-01-15')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('فتح العرض الساري', () {
    QuoteSummary q(String id) => QuoteSummary(
          quoteId: id,
          roomName: 'الصالة',
          status: 'sent',
          offerNumber: 'OF-1',
          total: 1000,
          versionId: 'v-$id',
        );

    test('عرض واحد بيتفتح هو، وأكتر من واحد بيفتح القايمة', () {
      expect(quoteToOpen([]), isNull);
      expect(quoteToOpen([q('q1')]), 'q1');
      expect(quoteToOpen([q('q1'), q('q2')]), isNull);
    });

    testWidgets('الزرار بيفتح المحرر على العرض الساري', (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          quoteBuilderProvider('o1').overrideWith((ref) async => QuoteBuilderData(
                requestId: 'o1',
                orderNumber: 'OM-1',
                customerName: 'منى',
                rooms: const [],
                quotes: [q('q1')],
              )),
          quoteDraftProvider('q1').overrideWith((ref) async => QuoteDraftData(
                quoteId: 'q1',
                roomName: 'الصالة',
                versionId: 'v1',
                status: 'draft',
                offerNumber: '',
                items: const [],
                materials: const [],
                paymentTerms: '',
                warrantyTerms: '',
                executionPeriod: '',
                exclusions: '',
                pricingConfidence: 'confirmed',
                depositPercent: 40,
                validUntil: '',
                total: 0,
              )),
        ],
        child: MaterialApp(
          theme: buildStaffTheme(
              const Sizes(width: 412, height: 2000, scale: 1, textScale: 1)),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: _OpenQuoteProbe(),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();

      final screen = tester.widget<EmployeeQuoteBuilderScreen>(
          find.byType(EmployeeQuoteBuilderScreen));
      expect(screen.quoteId, 'q1');
      expect(tester.takeException(), isNull);
    });
  });
}

class _OpenQuoteProbe extends ConsumerWidget {
  const _OpenQuoteProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => openOrderCurrentQuote(context, ref, 'o1'),
          child: const Text('افتح'),
        ),
      ),
    );
  }
}

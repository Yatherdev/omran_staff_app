// فلوس عرض السعر: الإجمالي = مجموع البنود، والمقدم والباقي بيتحسبوا منه.
//
// البند الأول: ٤ متر × ٣٠٠٠ = ١٢٠٠٠، والبند التاني: ٤ وحدات × ٨٠٠ = ٣٢٠٠.
// الإجمالي لازم يطلع ١٥٢٠٠، والمقدم ٤٠٪ = ٦٠٨٠، والباقي ٩١٢٠ — من غير ما
// الشاشة تاخد إجمالي محفوظ من الداتابيز.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_editor.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

void main() {
  QuoteDraftData draft({double firstPrice = 3000, double? storedTotal}) =>
      QuoteDraftData(
        quoteId: 'q1',
        roomName: 'الصالة',
        versionId: 'v1',
        status: 'draft',
        offerNumber: '',
        items: [
          QuoteDraftItem(
            title: 'وحدة تحت السلم',
            kind: 'unit',
            pricingMethod: 'بالمتر الطولي',
            basisLine: '٤ متر طولي × ٣٠٠٠ ج.م للمتر',
            qty: 4,
            unit: 'م',
            unitPrice: firstPrice,
            storeys: 1,
          ),
          QuoteDraftItem(
            title: 'درج إضافي',
            kind: 'unit',
            pricingMethod: 'بالوحدة',
            basisLine: '٤ وحدات × ٨٠٠ ج.م',
            qty: 4,
            unit: 'وحدة',
            unitPrice: 800,
            storeys: 1,
          ),
        ],
        materials: const [],
        paymentTerms: '٪٤٠/٪٣٠/٪٣٠',
        warrantyTerms: '٥ سنوات هيكل',
        executionPeriod: '٤٥ يوم',
        exclusions: '',
        pricingConfidence: 'confirmed',
        depositPercent: 40,
        validUntil: '',
        // إجمالي محفوظ غلط عمدًا: الشاشة لازم تتجاهله وتحسب من البنود.
        total: storedTotal ?? 19300,
        leadDays: 45,
        warrantyMonths: 24,
        replacementDays: 14,
      );

  Widget screen(QuoteDraftData d) => ProviderScope(
        overrides: [
          quoteDraftProvider('q1').overrideWith((ref) async => d),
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

  testWidgets('الإجمالي مجموع البنود والمقدم والباقي منه', (tester) async {
    await tester.pumpWidget(screen(draft()));
    await tester.pumpAndSettle();

    // ٤×٣٠٠٠ + ٤×٨٠٠ = ١٥٢٠٠
    expect(find.text(formatEgpAr(15200)), findsWidgets);
    // ٤٠٪ من ١٥٢٠٠
    expect(find.text(formatEgpAr(6080)), findsOneWidget);
    // الباقي
    expect(find.text(formatEgpAr(9120)), findsOneWidget);
    // الإجمالي المحفوظ (١٩٣٠٠) مايتعرضش خالص
    expect(find.text(formatEgpAr(19300)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تغيير سعر بند بيغيّر الإجمالي والمقدم والباقي', (tester) async {
    await tester.pumpWidget(screen(draft(firstPrice: 4000)));
    await tester.pumpAndSettle();

    // ٤×٤٠٠٠ + ٤×٨٠٠ = ١٩٢٠٠، المقدم ٧٦٨٠، الباقي ١١٥٢٠
    expect(find.text(formatEgpAr(19200)), findsWidgets);
    expect(find.text(formatEgpAr(7680)), findsOneWidget);
    expect(find.text(formatEgpAr(11520)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

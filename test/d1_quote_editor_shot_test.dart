// صورة مرجعية لمحرر عرض السعر بمقاس موبايل: الشاشة اللي الموظف بيسعّر فيها.
//
// الغرض إن أي تغيير في الشكل يبان في الصورة قبل ما حد يفتح التطبيق، والمقاس
// هو مقاس الموبايل اللي بيستخدمه الخبير فعلاً.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_editor.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final draft = QuoteDraftData(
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
        unitPrice: 3000,
        storeys: 1,
      ),
      QuoteDraftItem(
        title: 'درج إضافية',
        kind: 'unit',
        pricingMethod: 'بالوحدة',
        basisLine: '٤ وحدات × ٨٠٠ ج.م',
        qty: 4,
        unit: 'وحدة',
        unitPrice: 800,
        storeys: 1,
      ),
    ],
    materials: [
      QuoteDraftMaterial(name: 'خشب MDF', code: 'AL-07', kind: 'معدن'),
      QuoteDraftMaterial(name: 'رخام جلالة', code: 'GR-04', kind: 'حجر'),
    ],
    paymentTerms: '٪٤٠/٪٣٠/٪٣٠',
    warrantyTerms: '٥ سنوات هيكل',
    executionPeriod: '٤٥ يوم من تاريخ التعاقد',
    exclusions: 'أعمال الكهرباء والسباكة',
    pricingConfidence: 'confirmed',
    depositPercent: 40,
    validUntil: '2026-12-30',
    total: 15200,
    leadDays: 45,
    warrantyMonths: 24,
    replacementDays: 14,
  );

  testWidgets('محرر العرض بمقاس موبايل', (tester) async {
    await pumpStaffScreen(
      tester,
      const EmployeeQuoteBuilderScreen(orderId: 'r-1', quoteId: 'q1'),
      overrides: [
        ...sampleOverrides(),
        quoteDraftProvider('q1').overrideWith((ref) async => draft),
      ],
      size: phoneSize,
    );
    await expectStaffGolden(tester, 'd1_quote_editor', dir: 'goldens_d1');
  });

  // الشروط والتسعير: الحقول اللي بتغذي ورقة العرض والعقد.
  for (final (name, size, dy) in [
    ('d1_quote_terms_phone', phoneSize, 1500.0),
    ('d1_quote_terms_tablet', tabletSize, 1900.0),
  ]) {
    testWidgets('الشروط والتسعير — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const EmployeeQuoteBuilderScreen(orderId: 'r-1', quoteId: 'q1'),
        overrides: [
          ...sampleOverrides(),
          quoteDraftProvider('q1').overrideWith((ref) async => draft),
        ],
        size: size,
      );
      if (size.width > 600) {
        await tester.dragUntilVisible(
          find.text('مدة الاستبدال (أيام)'),
          find.byType(Scrollable).first,
          const Offset(0, -300),
        );
      } else {
        await tester.drag(find.byType(Scrollable).first, Offset(0, -dy));
      }
      await tester.pumpAndSettle();
      await expectStaffGolden(tester, name, dir: 'goldens_d1');
    });
  }
}

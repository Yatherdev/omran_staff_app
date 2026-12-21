// اتجاه ١ — تفاصيل الطلب: أرقام حقيقية من managerOrderProvider مش صفوف عامة.

import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_order_detail_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('بتعرض رقم الطلب والعميل والفلوس', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerOrderDetailScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: tabletSize);

    expect(find.text('OM-001149'), findsOneWidget);
    expect(find.text('منى عبد الرحمن'), findsWidgets);
    expect(find.textContaining('٨٤,٠٠٠'), findsOneWidget); // الإجمالي
    expect(find.textContaining('٣٣,٦٠٠'), findsOneWidget); // المدفوع
    expect(find.textContaining('٥٠,٤٠٠'), findsOneWidget); // المتبقي
  });

  testWidgets('المتبقي = الإجمالي − المدفوع', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerOrderDetailScreen(orderId: 'r-1'),
        overrides: sampleOverrides(), size: tabletSize);
    // ٨٤٠٠٠ − ٣٣٦٠٠ = ٥٠٤٠٠ — مطابقة الأرقام على الشاشة
    expect(find.textContaining('٥٠,٤٠٠'), findsOneWidget);
  });
}

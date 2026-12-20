import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/employee/employee_quote_document_screen.dart';

import 'support/staff_harness.dart';

/// مستند عرض السعر: الأرقام اللي العميل بيشوفها لازم تطلع من نفس الحقول
/// اللي الدالة بترجعها — مش شرطات.
void main() {
  setUpAll(loadStaffFonts);

  Future<List<String>> texts(WidgetTester tester) async {
    await pumpStaffScreen(
      tester,
      const EmployeeQuoteDocumentScreen(orderId: 'r-1', versionId: 'v-1'),
      overrides: sampleOverrides(),
    );
    return tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
  }

  testWidgets('الإجماليات بتظهر بأرقام عربية', (tester) async {
    final all = await texts(tester);
    expect(all.any((s) => s.contains('٦٠٬٠٠٠')), isTrue,
        reason: 'إجمالي البنود');
    expect(all.any((s) => s.contains('٦٤٬٠٠٠')), isTrue,
        reason: 'إجمالي العرض');
    expect(all.any((s) => s.contains('٣٨٬٤٠٠')), isTrue, reason: 'الباقي');
  });

  testWidgets('البنود بتظهر بأسمائها', (tester) async {
    final all = await texts(tester);
    expect(all.any((s) => s.contains('دولاب ٣ ضلفة')), isTrue);
    expect(all.any((s) => s.contains('تسريحة')), isTrue);
  });
}

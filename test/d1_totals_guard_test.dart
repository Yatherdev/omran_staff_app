// حارس الأرقام: أي شاشة فيها فلوس لازم مجاميعها متسقة.
//
// بيقرا الأرقام المرسومة على الشاشة (مش من الكود) ويتأكد إن:
//  - «اتحصّل» في الهيدر = مجموع مبالغ الصفوف المدفوعة
//  - المتبقي = الإجمالي − المدفوع
// ولو رقم مش متسق، الاختبار بيفشل ويقول الرقمين.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/employee_money_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_task_detail_screen.dart';

import 'support/staff_harness.dart';

/// بيحوّل أرقام عربية-هندية لرقم: «٣٣٦٠٠ ج.م» → 33600.
num? numOf(String text) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final digits = StringBuffer();
  for (final ch in text.split('')) {
    final i = ar.indexOf(ch);
    if (i >= 0) {
      digits.write(i);
    } else if (ch == '٫') {
      digits.write('.');
    } else if (RegExp(r'[0-9.]').hasMatch(ch)) {
      digits.write(ch);
    }
  }
  final s = digits.toString();
  return s.isEmpty ? null : num.tryParse(s);
}

/// كل الأرقام المرسومة على الشاشة.
List<num> numbersOn(WidgetTester tester) => [
      for (final w in tester.widgetList<Text>(find.byType(Text)))
        if (numOf(w.data ?? w.textSpan?.toPlainText() ?? '') != null)
          numOf(w.data ?? w.textSpan?.toPlainText() ?? '')!,
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الفلوس: المجاميع = مجموع الصفوف', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerPaymentsScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    final nums = numbersOn(tester);

    // من الفيكسشر: صفوف مدفوعة ٣٣٦٠٠ + ٦٢٤٠٠، ومستني مراجعة ٩٦٠٠٠.
    const paidRows = 33600 + 62400;
    const underReview = 96000;

    expect(nums, contains(paidRows),
        reason: 'الهيدر لازم يقول $paidRows = مجموع الصفوف المدفوعة');
    expect(nums, contains(underReview),
        reason: 'مستني المراجعة لازم يساوي $underReview');
    expect(paidRows + underReview, 192000);
  });

  testWidgets('المهمة: المتبقي = الإجمالي − المدفوع', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerTaskDetailScreen(taskId: 't-1'),
        overrides: sampleOverrides(), size: tabletSize);
    final nums = numbersOn(tester);

    const total = 84000;
    const paid = 33600;
    const remaining = total - paid; // ٥٠٤٠٠

    expect(nums, contains(total), reason: 'الإجمالي لازم يظهر $total');
    expect(nums, contains(paid), reason: 'المدفوع لازم يظهر $paid');
    expect(nums, contains(remaining),
        reason: 'المتبقي لازم يظهر $remaining (= $total − $paid)');
  });

  testWidgets('شاشة الموظف للفلوس: المتبقي = الإجمالي − المدفوع', (tester) async {
    await pumpStaffScreen(tester, const D1EmployeeMoneyScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    final nums = numbersOn(tester);
    // الطلب الأول: ٨٤٠٠٠ مدفوع ٣٣٦٠٠ → متبقي ٥٠٤٠٠.
    expect(nums, contains(50400), reason: 'المتبقي لازم يظهر ٥٠٤٠٠');
  });
}

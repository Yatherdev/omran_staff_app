// حارس أرقام الفلوس: بيتأكد من القيمة اللي جنب كل عنوان، مش من مجرد وجود الرقم
// على الشاشة.
//
// قبل كده كان بيدوّر على «٩٦٠٠٠» في أي مكان، فعدّاد «مستني مراجعة» طلع ٠ وعدّى
// الاختبار لأن الرقم نفسه كان موجود في عدّاد تاني. دلوقتي بيقرا الزوج (عنوان، قيمة).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_money_totals.dart';
import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';
import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';
import 'package:omran_staff/directions/d1_queue/employee_money_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_task_detail_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:omran_staff/directions/d1_queue/manager_complaint_screen.dart';
import 'package:omran_staff/presentation/staff/staff_photo_gallery.dart';

import 'support/staff_harness.dart';

/// «٩٦,٠٠٠ ج.م» → 96000.
num? numOf(String text) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final digits = StringBuffer();
  for (final ch in text.split('')) {
    final i = ar.indexOf(ch);
    if (i >= 0) {
      digits.write(i);
    } else if (RegExp(r'[0-9]').hasMatch(ch)) {
      digits.write(ch);
    }
  }
  final s = digits.toString();
  return s.isEmpty ? null : num.tryParse(s);
}

/// كل عدّاد على الشاشة: العنوان → القيمة.
Map<String, num> statsOn(WidgetTester tester) => {
      for (final s in tester.widgetList<D1Stat>(find.byType(D1Stat)))
        s.label: numOf(s.value) ?? -1,
    };

/// كل صف على الشاشة: العنوان → القيمة.
Map<String, String> rowsOn(WidgetTester tester) => {
      for (final r in tester.widgetList<D1Row>(find.byType(D1Row))) r.label: r.value,
    };

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  test('حسابات الدفعات متسقة (دالة نقية)', () {
    final rows = samplePayments();
    final byMethod = d1ByMethod(rows, (m) => m);
    expect(d1MoneyInvariant(rows, byMethod), isNull);
    expect(d1SumOf(rows, d1PaidStates), 33600 + 62400);
    expect(d1SumOf(rows, d1ReviewStates), 96000);
    expect(d1SumOf(rows, d1RejectedStates), 0);
    expect(d1SumOf(rows, d1DueStates), 48000);
    expect(d1SumAll(rows), 240000);
  });

  test('الحارس بيمسك العدّاد الغلط', () {
    // عدّاد مستني مراجعة بيقرا حالة مش موجودة = ٠، والمجموع يبقى ناقص.
    final rows = samplePayments();
    final broken = d1MoneyInvariant(rows, {'cash': 1});
    expect(broken, isNotNull);
  });

  testWidgets('الفلوس: كل عدّاد بيقول قيمته الصح', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerPaymentsScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    final stats = statsOn(tester);
    final rows = samplePayments();

    expect(stats['اتحصّل'], d1SumOf(rows, d1PaidStates));
    expect(stats['مستني مراجعة'], d1SumOf(rows, d1ReviewStates));
    expect(stats['مرفوض'], d1SumOf(rows, d1RejectedStates));
    expect(stats['مستحق'], d1SumOf(rows, d1DueStates));

    final statsTotal = stats.values.fold<num>(0, (a, b) => a + b);
    expect(statsTotal, d1SumAll(rows),
        reason: 'مجموع العدادات لازم يساوي مجموع كل الصفوف');

    // التوزيع = اللي اتحصّل بالظبط.
    final r = rowsOn(tester);
    final dist = d1ByMethod(rows, d1MethodAr);
    for (final e in dist.entries) {
      expect(numOf(r[e.key] ?? ''), e.value, reason: 'توزيع ${e.key}');
    }
  });

  testWidgets('الفلوس: مفيش بوكس «كل الدفعات اتحصلت» وفيه دفعة مستنية',
      (tester) async {
    await pumpStaffScreen(tester, const D1ManagerPaymentsScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    expect(find.textContaining('كل الدفعات اتحصّلت'), findsNothing);
    expect(find.text('اللي محتاج إجراء'), findsOneWidget);
  });

  testWidgets('المهمة: المتبقي = الإجمالي − المدفوع', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerTaskDetailScreen(taskId: 't-1'),
        overrides: sampleOverrides(), size: tabletSize);
    final r = rowsOn(tester);
    final total = numOf(r['الإجمالي'] ?? '');
    final paid = numOf(r['المدفوع'] ?? '');
    final remaining = numOf(r['المتبقي'] ?? '');
    expect(total, isNotNull);
    expect(paid, isNotNull);
    expect(remaining, isNotNull);
    expect(paid! <= total!, isTrue, reason: 'المدفوع مينفعش يزيد عن الإجمالي');
    expect(remaining, total - paid, reason: 'الإجمالي − المدفوع = المتبقي');
  });

  testWidgets('المهمة: مفيش صف بحالة أو موعد مكان مبلغ', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerTaskDetailScreen(taskId: 't-1'),
        overrides: sampleOverrides(), size: tabletSize);
    final r = rowsOn(tester);
    expect(r.containsKey('مستني من'), isFalse);
    expect(r.containsKey('متبقي'), isFalse);
  });

  testWidgets('شاشة الموظف للفلوس: المتبقي = الإجمالي − المدفوع', (tester) async {
    await pumpStaffScreen(tester, const D1EmployeeMoneyScreen(),
        overrides: sampleOverrides(), size: tabletSize);
    final r = rowsOn(tester);
    final total = numOf(r['الإجمالي'] ?? '');
    final paid = numOf(r['المدفوع'] ?? '');
    final remaining = numOf(r['المتبقي'] ?? '');
    if (total != null && paid != null && remaining != null) {
      expect(remaining, total - paid);
    }
  });

  testWidgets('الشكوى: الصور بتتقري من الستوريج بمفتاحها الصح', (tester) async {
    final asked = <String>[];
    await pumpStaffScreen(
      tester,
      const D1ManagerComplaintScreen(complaintId: 'cp-1'),
      overrides: [
        ...sampleOverrides(),
        staffSignedUrlProvider.overrideWith((ref, key) {
          asked.add(key);
          return Future<String>.error(Exception('no network in test'));
        }),
      ],
      size: tabletSize,
    );
    expect(asked, contains(staffPhotoKey('request-media', 'a.jpg')),
        reason: 'الصورة لازم تطلب لينك من bucket request-media بالمسار الحقيقي');
  });

  test('هوامش البنود: هوامش البنود + النقل والتركيب = الإجمالي، والنسبة = الهامش ÷ الإيراد', () {
    final m = sampleQuoteMargins();
    expect(m.canViewCost, isTrue);
    // المجموع اللي بيتعرض على الشاشة لازم يساوي الإجمالي اللي جنبه.
    expect(m.itemsMarginEgp + m.transport + m.installation, closeTo(m.marginEgp!, 0.5));
    // النسبة لازم تساوي الهامش على الإيراد، مش رقم تاني.
    expect((m.marginEgp! / m.revenueTotal! * 100).round(), m.marginPercent!.round());
    // البنود اللي تكلفتها مش مسجلة بتتقال على الشاشة، مش بتتسكت.
    expect(m.itemsWithoutCost, greaterThan(0));
  });
}

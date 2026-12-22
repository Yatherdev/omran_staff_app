// الرئيسية عند المدير على الموبايل: كل لبلة وكل رقم ظاهرين كاملين،
// ومفيش عمود بيغيب، ومفيش نص بيتقطع بنقط.
//
// الرندر widget-test للشاشة الحقيقية. الأرقام fixtures.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/presentation/staff/manager/manager_screens.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);
const Size tablet1024 = Size(1024, 768);

Future<void> pumpHome(WidgetTester tester, Size size) async {
  final session = staffSessionOf(area: 'manager');
  await pumpStaffScreen(
    tester,
    // تاريخ ثابت: الهيدر بيطبع «النهارده»، والصور المرجعية بتفشل كل يوم
    // اليوم اللي التاريخ بيتغيّر فيه. التاريخ ده هو نفس يوم الصورة الحالية.
    ManagerDashboardScreen(today: DateTime(2026, 12, 21)),
    overrides: sampleOverrides(session: session),
    size: size,
  );
}

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الرئيسية على ٣٩٠: مفيش نص مقطوع ومفيش عمود غايب', (tester) async {
    await pumpHome(tester, phone390);

    // ١) مفيش سطر واحد في الشاشة اتقطع فعلًا (قياس الرندر، مش إعداد النص)
    final cut = <String>[];
    for (final el in find.byType(RichText).evaluate()) {
      final rp = el.renderObject as RenderParagraph;
      final text = rp.text.toPlainText();
      if (text.trim().isEmpty) continue;
      if (rp.didExceedMaxLines) cut.add(text);
    }
    expect(cut, isEmpty, reason: 'نصوص اتقطعت على الموبايل: $cut');

    // ٢) كل لبلة وكل عميل وكل حالة وكل مبلغ ظاهرين
    expect(find.text('إيراد الشهر'), findsOneWidget);
    expect(find.text('المحصّل'), findsOneWidget);
    expect(find.text('المتبقي'), findsOneWidget);
    for (final h in ['الطلب', 'العميل', 'الحالة', 'الإجمالي']) {
      expect(find.text(h), findsWidgets, reason: 'عمود «$h» غايب على الموبايل');
    }
    // ٣) عدد المبالغ الظاهرة = ٣ عدّادات بمبالغ + ٣ طلبات (الطلبات المفتوحة عدّها عدد)
    final amounts = find
        .byType(RichText)
        .evaluate()
        .map((e) => (e.widget as RichText).text.toPlainText())
        .where((s) => s.contains('ج.م'))
        .length;
    expect(amounts, 6, reason: 'عدد المبالغ مش مطابق (٣ عدّادات + ٣ طلبات)');

    await expectStaffGolden(tester, 'home_phone', dir: 'goldens');
  });

  testWidgets('التابلت ١٠٢٤ لسه شغال', (tester) async {
    await pumpHome(tester, tablet1024);
    expect(find.text('الطلب'), findsOneWidget); // رأس جدول، مش لبلات كارت
    for (final el in find.byType(RichText).evaluate()) {
      final rp = el.renderObject as RenderParagraph;
      expect(rp.didExceedMaxLines, isFalse,
          reason: 'نص مقطوع على التابلت: "${rp.text.toPlainText()}"');
    }
    await expectStaffGolden(tester, 'home_tablet', dir: 'goldens');
  });
}

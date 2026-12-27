// حراسة المبالغ: الرقم كامل، والوحدة ما بتنفصلش، ومفيش قص على أي مبلغ.
//
// ملاحظة مهمة: الأصفار العربية (٠) في خط IBM Plex Sans Arabic بتترسم نقط،
// فـ«٤٨,٠٠٠» بتبان «٤٨,٠٠٠» — بس اللي على الشاشة هو الرقم كامل مش «...».
// التست ده بيقفل النص نفسه (مش شكل الحرف) عشان أي قص حقيقي يبان فورًا.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/core/formatters.dart';
import 'package:omran_staff/core/theme/app_colors.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';
import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';
import 'package:omran_staff/directions/d1_queue/employee_money_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  test('المبلغ نصه كامل والوحدة ملزوقة فيه بمسافة غير قابلة للكسر', () {
    expect(formatEgpAr(156000), '١٥٦,٠٠٠\u00A0ج.م');
    expect(formatEgpAr(84000), '٨٤,٠٠٠\u00A0ج.م');
    expect(formatEgpAr(0), '٠\u00A0ج.م');
    for (final v in [48000.0, 96600.0, 240000.0, 1300600.0]) {
      final s = formatEgpAr(v);
      expect(s.contains('…'), isFalse, reason: 'المبلغ $v فيه نقط قص');
      expect(s.contains('...'), isFalse, reason: 'المبلغ $v فيه نقط قص');
      // الوحدة ملزوقة بالرقم بمسافة غير قابلة للكسر
      expect(s.endsWith('\u00A0ج.م'), isTrue, reason: 'وحدة المبلغ $v مش ملزوقة');
    }
  });

  test('سبب التأخير بأرقام عربية زي باقي الشاشة', () {
    final p = d1PriorityOf(
      isLate: true,
      daysLate: 3,
      status: 'in_production',
      total: 156000,
      paid: 62400,
      lastMessageAt: null,
      staffFirstActionAt: null,
    );
    expect(p.reason, 'فات الموعد ٣ يوم');
    expect(p.reason.contains('3'), isFalse);
  });

  // كل شاشة فيها مبالغ: مفيش Text لمبلغ متظبط على القص.
  final screens = <String, Widget>{
    'queue': const D1QueueScreen(),
    'employee_money': const D1EmployeeMoneyScreen(),
    'manager_orders': const D1ManagerOrdersScreen(),
    'manager_money': const D1ManagerPaymentsScreen(),
  };

  for (final e in screens.entries) {
    testWidgets('مبالغ ${e.key} كاملة على ٣٩٠ ومفيش قص', (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: phone390);
      var seen = 0;
      for (final el in find.byType(Text).evaluate()) {
        final t = el.widget as Text;
        final data = t.data ?? '';
        if (!data.contains('ج.م')) continue;
        seen++;
        expect(t.overflow, isNot(TextOverflow.ellipsis),
            reason: 'مبلغ متظبط على القص في ${e.key}: "$data"');
        expect(data.contains('…'), isFalse, reason: 'مبلغ فيه نقط قص في ${e.key}: "$data"');
      }
      expect(seen, greaterThan(0), reason: 'مفيش مبالغ ظاهرة في ${e.key}');
    });
  }

  // كروت «الشغل»: كل سطر ثانوي بنفس المقاس والوزن واللون — مفيش كارت مميّز.
  testWidgets('كروت الطابور بنفس التنسيق', (tester) async {
    await pumpStaffScreen(tester, const D1QueueScreen(),
        overrides: sampleOverrides(), size: phone390);
    final quiet = <TextStyle>[];
    // الكروت بس: خانة البحث فوق القايمة مش كارت، ومقاس خطها مش مقاس
    // السطر الوصفي جوه الكارت.
    for (final el in find
        .descendant(of: find.byType(D1Card), matching: find.byType(Text))
        .evaluate()) {
      final t = el.widget as Text;
      final st = t.style;
      if (st == null) continue;
      // w400 = السطر الوصفي (سبب الانتظار). رقم الطلب بنفس اللون بس w700
      // عن قصد (تسلسل بصري)، فمش داخل المقارنة.
      if (st.color == AppColors.staffQuietText &&
          st.fontWeight == FontWeight.w400 &&
          (t.data ?? '').isNotEmpty) {
        quiet.add(st);
      }
    }
    expect(quiet.length, greaterThanOrEqualTo(4),
        reason: 'سطور النص الثانوي في الكروت مش ظاهرة');
    final sizes = quiet.map((s) => s.fontSize).toSet();
    final weights = quiet.map((s) => s.fontWeight).toSet();
    expect(sizes.length, 1, reason: 'فيه أكتر من مقاس لسطر واحد: $sizes');
    expect(weights.length, 1, reason: 'فيه أكتر من وزن لسطر واحد: $weights');
  });
}

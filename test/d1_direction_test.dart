// اتجاه ١ — «الطابور»: الاختبار بيرندر كل شاشة في الاتجاه وبيصورها،
// وبيتأكد إن منطق الأولوية بيرتّب صح.

import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  group('منطق الأولوية', () {
    test('المتأخر بيسبق كل حاجة', () {
      final p = d1PriorityOf(
        isLate: true,
        daysLate: 2,
        status: 'in_production',
        total: 100,
        paid: 40,
        lastMessageAt: null,
        staffFirstActionAt: null,
      );
      expect(p.score, 0);
      expect(p.action, contains('موعد جديد'));
    });

    test('الجديد مستني مني، والمستني العميل مش مستعجل', () {
      final mine = d1PriorityOf(
        isLate: false,
        daysLate: 0,
        status: 'new',
        total: 0,
        paid: 0,
        lastMessageAt: null,
        staffFirstActionAt: null,
      );
      final waiting = d1PriorityOf(
        isLate: false,
        daysLate: 0,
        status: 'awaiting_customer',
        total: 500,
        paid: 0,
        lastMessageAt: null,
        staffFirstActionAt: null,
      );
      expect(mine.score, lessThan(waiting.score));
      expect(waiting.reason, contains('مش مستني منك'));
    });
  });

  group('شاشات الاتجاه', () {
    testWidgets('الطابور', (tester) async {
      await pumpStaffScreen(tester, const D1QueueScreen(),
          overrides: sampleOverrides(), size: tabletSize);
      expect(find.text('الشغل'), findsOneWidget);
      // شريط التصنيفات كامل وكل تصنيف جنبه عدده الحقيقي.
      expect(find.textContaining('متأخر'), findsWidgets);
      expect(find.textContaining('الكل'), findsWidgets);
      expect(find.textContaining('المعاينة'), findsWidgets);
      await expectStaffGolden(tester, 'd1_queue', dir: 'goldens_d1');
    });

    testWidgets('الطلب', (tester) async {
      await pumpStaffScreen(tester, const D1OrderScreen(orderId: 'r-1'),
          overrides: sampleOverrides(), size: tabletSize);
      expect(find.text('الخطوة الجاية'), findsOneWidget);
      await expectStaffGolden(tester, 'd1_order', dir: 'goldens_d1');
    });

    testWidgets('عرض السعر', (tester) async {
      await pumpStaffScreen(tester, const D1QuoteScreen(orderId: 'r-1'),
          overrides: sampleOverrides(), size: tabletSize);
      expect(find.text('إجمالي الوحدة'), findsOneWidget);
      expect(find.text('المقدم المطلوب (٪٤٠)'), findsOneWidget);
      expect(find.text('الباقي بعد المقدم'), findsOneWidget);
      await expectStaffGolden(tester, 'd1_quote', dir: 'goldens_d1');
    });

    testWidgets('الحالة الفاضية', (tester) async {
      await pumpStaffScreen(tester, const D1QueueScreen(),
          overrides: sampleOverrides(empty: true), size: tabletSize);
      expect(find.text('مفيش شغل دلوقتي'), findsOneWidget);
      await expectStaffGolden(tester, 'd1_queue_empty', dir: 'goldens_d1');
    });
  });
}

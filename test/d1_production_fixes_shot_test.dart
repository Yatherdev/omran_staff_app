// شاشات النجار بعد إصلاحات التأخير والتسليم وإغلاق المهام.
//
// الريندرز دي هي الدليل البصري على المقاسين: أمر الإنتاج · المهام · التأخير.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_delay_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_tasks_screen.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('أمر الإنتاج — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionOrderScreen(orderId: 'r-1'),
        size: size,
        overrides: sampleOverrides(),
      );
      await expectStaffGolden(tester, 'd1_prod_order_$name', dir: 'goldens_d1');
    });

    testWidgets('مهام الورشة — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionTasksScreen(),
        size: size,
        overrides: sampleOverrides(),
      );
      await expectStaffGolden(tester, 'd1_prod_tasks_$name', dir: 'goldens_d1');
    });

    testWidgets('تسجيل التأخير — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionDelayScreen(orderId: 'r-1'),
        size: size,
        overrides: sampleOverrides(),
      );
      await expectStaffGolden(tester, 'd1_prod_delay_$name', dir: 'goldens_d1');
    });
  }

  // طلب جاهز للتسليم: لازم يبان فيه زرار «التسليم» و«إعادة تصنيع».
  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('أمر إنتاج جاهز للتسليم — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionOrderScreen(orderId: 'r-1'),
        size: size,
        overrides: [
          ...sampleOverrides(),
          productionOrderProvider.overrideWith(
            (ref, id) async => {
              'order': {
                'order_number': 'OM-001150',
                'status': 'ready_for_delivery',
              },
              'customer_name': 'كريم سيد',
              'contract': {'delivery_date': '2026-12-24'},
              'stage_defs': [
                {
                  'key': 'manufacturing',
                  'name_ar': 'قيد التصنيع',
                  'position': 1,
                },
                {'key': 'finishing', 'name_ar': 'التشطيب', 'position': 2},
                {'key': 'handover', 'name_ar': 'التسليم', 'position': 3},
              ],
              'stage_by_key': {
                'manufacturing': {
                  'stage_key': 'manufacturing',
                  'happened_on': '2026-12-18',
                },
              },
              'stage_names': {
                'manufacturing': 'قيد التصنيع',
                'finishing': 'التشطيب',
                'handover': 'التسليم',
              },
              'photo_count_by_stage': {'manufacturing': 4},
              'stage_photos': {
                'manufacturing': ['a.jpg'],
              },
              'items': [
                {'title': 'دولاب ٣ ضلفة', 'qty': 1, 'unit': 'قطعة'},
              ],
              'drawings': [],
            },
          ),
        ],
      );

      // الزرارين تحت بلوك المقاسات والخامات والرسومات — بنمرّر لحد ما يبانوا.
      await tester.dragUntilVisible(
        find.text('إعادة تصنيع'),
        find.byType(Scrollable).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(find.text('التسليم'), findsWidgets);
      expect(find.text('إعادة تصنيع'), findsWidgets);
      await expectStaffGolden(
        tester,
        'd1_prod_delivery_$name',
        dir: 'goldens_d1',
      );
    });
  }

  // طلب من غير أي مرحلة مسجّلة: مفيش حاجة التأخير يتسجل عليها.
  // لازم الشاشة تقولها وتودّي على «سجّل مرحلة»، مش تسيب الزرار ساكت.
  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(1024, 768)),
  ]) {
    testWidgets('تأخير على طلب مفيهوش مرحلة — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionDelayScreen(orderId: 'r-1'),
        size: size,
        overrides: sampleOverrides(),
      );
      expect(find.text('مفيش مرحلة مسجّلة'), findsWidgets);
      expect(find.text('سجّل مرحلة الأول'), findsWidgets);
      expect(
        find.text('مفيش مرحلة على الطلب — مفيش حاجة يتسجل عليها'),
        findsWidgets,
      );
      await expectStaffGolden(
        tester,
        'd1_prod_delay_nostage_$name',
        dir: 'goldens_d1',
      );
    });
  }

  testWidgets(
    'تأخير على طلب فيه مرحلة — الشاشة بتقول التأخير هيتسجل على أنهي مرحلة',
    (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ProductionDelayScreen(orderId: 'r-1'),
        size: const Size(1024, 768),
        overrides: [
          ...sampleOverrides(),
          productionOrderProvider.overrideWith(
            (ref, id) async => {
              'order': {'order_number': 'OM-001150', 'status': 'in_production'},
              'customer_name': 'كريم سيد',
              'contract': {'delivery_date': '2026-12-24'},
              'stages': [
                {
                  'id': 's-1',
                  'stage_key': 'manufacturing',
                  'happened_on': '2026-12-18',
                },
              ],
              'stage_names': {'manufacturing': 'قيد التصنيع'},
              'items': const [],
              'drawings': const [],
            },
          ),
        ],
      );
      expect(find.text('مفيش مرحلة مسجّلة'), findsNothing);
      expect(find.text('قيد التصنيع'), findsWidgets);
      expect(find.text('اختار التاريخ'), findsWidgets);
      await expectStaffGolden(
        tester,
        'd1_prod_delay_stage_tablet',
        dir: 'goldens_d1',
      );
    },
  );

  testWidgets('شاشة التأخير بتقرا العميل وموعد التسليم من مكانهم الصح', (
    tester,
  ) async {
    await pumpStaffScreen(
      tester,
      const D1ProductionDelayScreen(orderId: 'r-1'),
      size: const Size(1024, 768),
      overrides: sampleOverrides(),
    );
    expect(find.text('كريم سيد'), findsOneWidget);
    expect(find.textContaining('ديسمبر'), findsWidgets);
  });
}

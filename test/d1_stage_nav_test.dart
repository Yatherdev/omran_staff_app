// اتجاه ١ — الضغط على المرحلة بيفتح شاشة تسجيل المرحلة، مش توست.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/employee_complaints_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_complaint_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_complaints_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_settings_edit_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_settings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_contract_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_delivered_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_material_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_materials_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturer_screen.dart';
import 'package:omran_staff/directions/d1_queue/resources_manufacturers_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_delay_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_status_change_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_notifications_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_record_stage_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_stages_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_stages_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';

import 'support/staff_harness.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('مراحل الإنتاج: ضغطة المرحلة بتفتح التسجيل', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ProductionStagesScreen(orderId: 'r-1'),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final cards = find.byType(D1Card);
    expect(cards, findsWidgets);

    await tester.tap(cards.first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ProductionRecordStageScreen), findsOneWidget);
  });

  testWidgets('شاشة المراحل: «سجّل المرحلة» بتفتح التسجيل', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1StagesScreen(orderId: 'r-1'),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final cta = find.text('سجّل المرحلة');
    expect(cta, findsWidgets);

    // آخر واحد هو زرار الـCTA (الأول عنوان السطر فوقه).
    await tester.tap(cta.last);
    await tester.pumpAndSettle();

    expect(find.byType(D1ProductionRecordStageScreen), findsOneWidget);
  });

  testWidgets('إشعار الإنتاج بيفتح أمر الشغل', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ProductionNotificationsScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final cards = find.byType(D1Card);
    expect(cards, findsWidgets);

    await tester.tap(cards.first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ProductionOrderScreen), findsOneWidget);
  });

  testWidgets('أمر الشغل: «سجّل المرحلة» بتفتح التسجيل', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ProductionOrderScreen(orderId: 'r-1'),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final cta = find.text('سجّل المرحلة');
    expect(cta, findsWidgets);

    await tester.tap(cta.last);
    await tester.pumpAndSettle();

    expect(find.byType(D1ProductionRecordStageScreen), findsOneWidget);
  });

  testWidgets('أمر الشغل: «سجّل تأخير» بتفتح شاشة التأخير', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ProductionOrderScreen(orderId: 'r-1'),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    // الإجراءات السريعة بقت تحت بلوك المقاسات والخامات والرسومات.
    await tester.dragUntilVisible(
      find.text('سجّل تأخير'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('سجّل تأخير'));
    await tester.pumpAndSettle();

    expect(find.byType(D1ProductionDelayScreen), findsOneWidget);
  });

  testWidgets('تغيير الحالة: الزرار مقفول لحد ما تختار', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1StatusChangeScreen(orderId: 'r-1'),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    D1NextAction cta() =>
        tester.widget<D1NextAction>(find.byType(D1NextAction));

    expect(cta().onPressed, isNull, reason: 'من غير اختيار مفيش تنفيذ');

    await tester.tap(find.byType(D1Card).last);
    await tester.pump();

    expect(cta().onPressed, isNotNull, reason: 'بعد الاختيار الزرار بيتفتح');
  });

  testWidgets('شاشة العقد بتفتح الطلب', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerContractScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final cta = find.text('افتح الطلب');
    expect(cta, findsWidgets);

    await tester.tap(cta.last);
    await tester.pumpAndSettle();

    expect(find.byType(D1ManagerOrderDetailScreen), findsOneWidget);
  });

  testWidgets('صف التسليم بيفتح تفاصيل الطلب', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerDeliveredScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final rows = find.byType(D1RowCard);
    expect(rows, findsWidgets);

    await tester.tap(rows.first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ManagerOrderDetailScreen), findsOneWidget);
  });

  testWidgets('صف المصنّع بيفتح شاشة المصنّع', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ResourcesManufacturersScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final rows = find.byType(D1RowCard);
    expect(rows, findsWidgets);

    await tester.tap(rows.first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ResourcesManufacturerScreen), findsOneWidget);
  });

  testWidgets('صف الخامة بيفتح شاشة الخامة', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ResourcesMaterialsScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );

    final rows = find.byType(D1RowCard);
    expect(rows, findsWidgets);

    await tester.tap(rows.first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ResourcesMaterialScreen), findsOneWidget);
  });

  testWidgets('صف الشكوى (موظف) بيفتح الشكوى', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ComplaintsScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );
    await tester.tap(find.byType(D1RowCard).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerComplaintScreen), findsOneWidget);
  });

  testWidgets('صف الشكوى (مدير) بيفتح الشكوى', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerComplaintsScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );
    await tester.tap(find.byType(D1RowCard).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerComplaintScreen), findsOneWidget);
  });

  testWidgets('صف الإعداد بيفتح شاشة التعديل', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerSettingsScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );
    await tester.tap(find.byType(D1RowCard).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerSettingsEditScreen), findsOneWidget);
  });

  testWidgets('التأخير: زرار الحفظ مقفول من غير سبب', (tester) async {
    // الطلب لازم يكون عليه مرحلة مسجّلة — التأخير بيتسجل عليها.
    await pumpStaffScreen(
      tester,
      const D1ProductionDelayScreen(orderId: 'r-1'),
      overrides: [
        ...sampleOverrides(),
        productionOrderProvider.overrideWith(
          (ref, id) async => {
            'order': {'order_number': 'OM-001150', 'status': 'in_production'},
            'customer_name': 'كريم سيد',
            'contract': {'delivery_date': '2026-12-24'},
            'stages': [
              {'id': 's-1', 'stage_key': 'manufacturing'},
            ],
            'stage_names': {'manufacturing': 'قيد التصنيع'},
            'items': const [],
            'drawings': const [],
          },
        ),
      ],
      size: phoneSize,
    );

    // مفيش تاريخ ومفيش سبب → الحفظ مش بيحصل، والزرار بيقول اختار التاريخ
    expect(find.text('اختار التاريخ'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'الخامة اتأخرت');
    await tester.pump();
    await tester.tap(find.text('اختار التاريخ').last);
    await tester.pumpAndSettle();

    // فتح منتقي التاريخ
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}

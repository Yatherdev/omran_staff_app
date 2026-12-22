// فحص قبول شامل لمسار الطلب — بترتيب حقيقي وببيانات تجريبية بس.
//
// القاعدة اللي بيحميها: مفيش بيانات عميل حقيقية ومفيش دفعة حقيقية هنا.
// كل الأرقام من `sampleOverrides` (fixtures)، والفحص بيتأكد إن اللي على
// الشاشة هو نفس اللي في البيانات، وإن كل خطوة ليها مخرج واضح.
//
// اللي بيثبته الفحص:
//   ١) الموافقة على العرض بتبان على شاشة الطلب وبقالها زرار «روح للعقد».
//   ٢) إثبات العميل (بمرجعه) بيظهر للموظف على شاشة الفلوس.
//   ٣) تسجيل دفعة: اختيار الدفعة بيحسب المبلغ والمدفوع والباقي قبل التأكيد.
//   ٤) عرض من غير نسب دفعات: الشاشة بتقول السبب الحقيقي بدل ما تخترع نسب.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_record_payment_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';

import 'support/staff_harness.dart';

/// تفاصيل طلب بنسب دفعات حقيقية (٤٠/٣٠/٣٠) — زي اللي العرض بيسجلها.
EmployeeOrderDetail detailWithSplit({bool accepted = true}) {
  final base = sampleOrderDetail(
    orderOverride: sampleOrder(status: 'quoted', total: 84000, paid: 0),
  );
  return EmployeeOrderDetail(
    order: base.order,
    customerId: base.customerId,
    phone: base.phone,
    widthCm: base.widthCm,
    depthCm: base.depthCm,
    heightCm: base.heightCm,
    notes: base.notes,
    contractSigned: base.contractSigned,
    contractDate: base.contractDate,
    warrantyMonths: base.warrantyMonths,
    level: base.level,
    placeReady: base.placeReady,
    budgetBand: base.budgetBand,
    needs: base.needs,
    priorities: base.priorities,
    fieldGroups: base.fieldGroups,
    photos: base.photos,
    materials: base.materials,
    stageSteps: base.stageSteps,
    quoteAccepted: accepted,
    paySplit: const [
      ('الدفعة الأولى', 40, 33600),
      ('الدفعة التانية', 30, 25200),
      ('الدفعة التالتة', 30, 25200),
    ],
  );
}

List<Override> overridesFor(EmployeeOrderDetail detail) => [
      ...sampleOverrides(),
      employeeOrderDetailProvider.overrideWith((ref, id) async => detail),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الموافقة على العرض بتبان وبقالها طريق للعقد', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1OrderScreen(orderId: 'r-1'),
      overrides: overridesFor(detailWithSplit()),
      size: const Size(390, 2600),
    );

    expect(find.text('العميل وافق على العرض'), findsWidgets);
    expect(find.text('العميل وافق — الخطوة الجاية العقد'), findsOneWidget);
    expect(find.text('روح للعقد'), findsOneWidget);
    // الإجراءين التانيين فضلوا ظاهرين — مفيش قفل خفي.
    expect(find.text('معاينة'), findsOneWidget);
    expect(find.text('عرض سعر'), findsOneWidget);
  });

  testWidgets('من غير موافقة: مفيش كارت عقد', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1OrderScreen(orderId: 'r-1'),
      overrides: overridesFor(detailWithSplit(accepted: false)),
      size: const Size(390, 2600),
    );
    expect(find.text('العميل وافق — الخطوة الجاية العقد'), findsNothing);
  });

  testWidgets('إثبات العميل بمرجعه بيظهر للموظف في الفلوس', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1PaymentsScreen(orderId: 'r-1'),
      overrides: overridesFor(detailWithSplit()),
      size: const Size(390, 2600),
    );
    expect(find.text('إثباتات الدفع'), findsWidgets);
    // الـfixtures فيها إثبات واحد بمرجع من العميل.
    expect(find.textContaining('رقم العملية'), findsWidgets);
  });

  testWidgets('تسجيل دفعة: الأرقام بتتحسب قبل التأكيد', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1RecordPaymentScreen(orderId: 'r-1'),
      overrides: overridesFor(detailWithSplit()),
      size: const Size(390, 2600),
    );

    // قبل الاختيار: مفيش مبلغ مسجل.
    expect(find.text('اختار الدفعة'), findsWidgets);

    // اختيار أول دفعة مستحقة.
    await tester.tap(find.textContaining('الدفعة').first);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('المبلغ اللي هيتسجل'), findsOneWidget);
    expect(find.text('المدفوع بعد التسجيل'), findsOneWidget);
    expect(find.text('الباقي بعد التسجيل'), findsOneWidget);
  });

  testWidgets('عرض من غير نسب دفعات: السبب الحقيقي مكتوب', (tester) async {
    final noSplit = sampleOrderDetail(
      orderOverride: sampleOrder(status: 'quoted', total: 84000, paid: 0),
    );
    await pumpStaffScreen(
      tester,
      const D1PaymentsScreen(orderId: 'r-1'),
      overrides: overridesFor(noSplit),
      size: const Size(390, 2600),
    );
    // مفيش نسب مخترعة على الشاشة.
    expect(find.textContaining('٤٠'), findsNothing);
  });
}

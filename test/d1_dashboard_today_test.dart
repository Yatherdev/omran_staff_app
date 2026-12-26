// لوحة المدير: «معاينات النهاردة» — المؤكدة النهاردة بس.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_screens.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);

List<Override> _overrides() => [
      ...sampleOverrides(),
      managerBookingsProvider
          .overrideWith((ref) async => sampleWorkshopBookings()),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('اليوم: معاينات النهاردة المؤكدة بس', (tester) async {
    await pumpStaffScreen(tester, const ManagerDashboardScreen(),
        overrides: _overrides(), size: phone390);

    expect(find.text('معاينات النهاردة'), findsOneWidget);
    // معاينة النهاردة المؤكدة ظاهرة.
    expect(find.text('إيمان صلاح'), findsOneWidget);
    // عنوان معاينة النهاردة ظاهر.
    expect(find.text('سمنود، الغربية'), findsOneWidget);
    // معاينة بكرة المؤكدة مش داخلة النهاردة.
    expect(find.text('٥ شارع النصر، المعادي، الدور التالت'), findsNothing);
    // والمعاينة اللي لسه مستنية تأكيد مش داخلة.
    expect(find.text('المنصورة، الدقهلية'), findsNothing);

    await expectStaffGolden(tester, 'd1_dashboard_today', dir: 'goldens_d1');

    // وقسم المعاينات تحت الطلبات — بننزل له ونصوّره.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await expectStaffGolden(tester, 'd1_dashboard_today_inspections',
        dir: 'goldens_d1');
  });
}

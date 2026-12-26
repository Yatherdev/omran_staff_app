// شاشة الورشة: تبويب «القادمة» وتبويب «المنتهية» في صفحة واحدة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/workshop_inspections_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';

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

  testWidgets('تبويب القادمة: المؤكد والفات واللي اتغيّر', (tester) async {
    await pumpStaffScreen(tester, const WorkshopInspectionsScreen(),
        overrides: _overrides(), size: phone390);

    expect(find.text('القادمة'), findsOneWidget);
    expect(find.text('المنتهية'), findsOneWidget);
    // الفات والمؤكد واللي اتغيّر — كل واحد بعلمه.
    expect(find.text('فات'), findsOneWidget);
    expect(find.text('مؤكد'), findsNWidgets(2));
    expect(find.text('اتغيّر — مستني تأكيد'), findsOneWidget);
    // اللي خلص مش في تبويب القادمة.
    expect(find.text('سامي عبد الله'), findsNothing);

    await expectStaffGolden(tester, 'd1_workshop_upcoming', dir: 'goldens_d1');
  });

  testWidgets('تبويب المنتهية: العميل والعنوان والتاريخ ومين عملها والملاحظة',
      (tester) async {
    await pumpStaffScreen(tester, const WorkshopInspectionsScreen(),
        overrides: _overrides(), size: phone390);

    await tester.tap(find.text('المنتهية'));
    await tester.pumpAndSettle();

    expect(find.text('سامي عبد الله'), findsOneWidget);
    expect(find.text('نادية شريف'), findsOneWidget);
    // مين عملها.
    expect(find.text('عملها: محمود الفني'), findsNWidgets(2));
    // الملاحظة.
    expect(find.textContaining('الصالة ٥×٤'), findsOneWidget);
    expect(find.textContaining('محتاجة عينة خشب'), findsOneWidget);
    // الجاي مش في السجل.
    expect(find.text('هدى فتحي'), findsNothing);

    await expectStaffGolden(tester, 'd1_workshop_done', dir: 'goldens_d1');
  });
}

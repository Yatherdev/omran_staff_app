// المعاينة: النص العربي، العنوان، والنتيجة — نص شغل الموظف اللي كان ناقص.
//
// القاعدة فيها staff_request_inspection وstaff_complete_inspection من
// migration 20261226000001، والتطبيق مكانش بينده على ولا واحدة منهم،
// فالحجز كان بيفضل «مستني تحقق» للأبد.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';
import 'package:omran_staff/directions/d1_queue/manager_booking_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_bookings_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_detail_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';
import 'package:omran_staff/presentation/staff/staff_labels.dart';

import 'support/staff_harness.dart';

/// نفس عرض الشاشة اللي بنشوفه على الموبايل الضيق.
const Size phone390 = Size(390, 844);

List<Override> _inspectionOverrides() => [
      ...sampleOverrides(),
      managerBookingsProvider
          .overrideWith((ref) async => sampleInspectionBookings()),
      managerOrderProvider.overrideWith(
          (ref, id) async => sampleManagerOrderInspection()),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  test('نوع الحجز «inspection» بيتكتب «معاينة» في الخريطتين', () {
    expect(bookingKindAr('inspection'), 'معاينة');
    expect(d1BookingKindAr('inspection'), 'معاينة');
    // والحالة اللي القاعدة بتكتبها بعد ما المعاينة تخلص.
    expect(d1StatusAr('done'), 'خلص');
  });

  testWidgets('قايمة الحجوزات: المعاينة بعنوانها وعلمها', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerBookingsScreen(),
        overrides: _inspectionOverrides(), size: phone390);

    // النوع عربي، ومفيش الكلمة الإنجليزية الخام.
    expect(find.text('inspection'), findsNothing);
    expect(find.textContaining('معاينة'), findsWidgets);
    // العنوان جوه سطر الحجز.
    expect(find.textContaining('٥ شارع النصر'), findsOneWidget);
    // الطلب اللي مستني معاينة علمه مختلف عن «مستني تأكيد».
    expect(find.text('محتاج معاينة'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_inspection_list', dir: 'goldens_d1');
  });

  testWidgets('تفاصيل المعاينة: العنوان وملاحظة العميل وسبب الانتظار',
      (tester) async {
    await pumpStaffScreen(
        tester, const D1ManagerBookingDetailScreen(bookingId: 'b-ins-1'),
        overrides: _inspectionOverrides(), size: phone390);

    expect(find.text('العنوان'), findsOneWidget);
    expect(find.text('ملاحظة العميل'), findsOneWidget);
    expect(find.text('الجرس مش شغال، كلمني قبل ما تطلع'), findsOneWidget);
    expect(find.text('محتاج معاينة'), findsOneWidget);
    expect(find.text('محتاجين نقيس الصالة والمطبخ قبل التسعير'), findsOneWidget);
    // الفعل اللي بيقفل المعاينة موجود.
    expect(find.text('سجّل نتيجة المعاينة'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_inspection_detail', dir: 'goldens_d1');
  });

  testWidgets('المعاينة اللي خلصت: النتيجة ظاهرة ومفيش أزرار', (tester) async {
    await pumpStaffScreen(
        tester, const D1ManagerBookingDetailScreen(bookingId: 'b-ins-2'),
        overrides: _inspectionOverrides(), size: phone390);

    expect(find.text('الصالة ٥×٤، المطبخ ٣×٢٫٥ — مفيش عوائق'), findsOneWidget);
    expect(find.text('سجّل نتيجة المعاينة'), findsNothing);
    expect(find.text('أكّد الحجز'), findsNothing);
    expect(find.text('ألغي الحجز'), findsNothing);

    await expectStaffGolden(tester, 'd1_inspection_done', dir: 'goldens_d1');
  });

  testWidgets('الطلب: محتاج معاينة وسببه، ومن غير «اطلب معاينة» وهو مستنيها',
      (tester) async {
    await pumpStaffScreen(
        tester, const D1ManagerOrderDetailScreen(orderId: 'r-1'),
        overrides: _inspectionOverrides(), size: phone390);

    // القسم تحت الفلوس: بننزل له قبل ما نتأكد منه.
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('المعاينة'), findsOneWidget);
    expect(find.text('محتاج معاينة'), findsOneWidget);
    expect(find.text('محتاجين نقيس الصالة والمطبخ قبل التسعير'), findsOneWidget);
    expect(find.text('عنوان المعاينة'), findsOneWidget);
    // مستني معاينة بالفعل: مفيش زرار بيطلبها تاني.
    expect(find.text('اطلب معاينة'), findsNothing);

    await expectStaffGolden(tester, 'd1_inspection_request',
        dir: 'goldens_d1');
  });

  testWidgets('الطلب في المراجعة: زرار «اطلب معاينة» موجود',
      (tester) async {
    await pumpStaffScreen(
        tester, const D1ManagerOrderDetailScreen(orderId: 'r-1'),
        overrides: [
          ...sampleOverrides(),
          managerOrderProvider.overrideWith((ref, id) async {
            final m = Map<String, dynamic>.from(sampleManagerOrder());
            m['order'] = {...(m['order'] as Map), 'status': 'in_review'};
            return m;
          }),
        ],
        size: phone390);

    expect(find.text('اطلب معاينة'), findsOneWidget);
    // ولا معاينة متسجلة ولا سبب: الصفوف بتفضل موجودة بالقيمة «لأ».
    expect(find.text('محتاج معاينة'), findsOneWidget);
  });
}

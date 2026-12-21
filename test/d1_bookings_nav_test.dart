// القدرة اللي كانت هتضيع في التحويل: تأكيد/إلغاء الحجز.
// القايمة بتفتح الحجز نفسه، والحجز فيه الزرارين — مش توست.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_booking_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_bookings_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الضغط على حجز في القايمة بيفتح الحجز نفسه', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerBookingsScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    await tester.tap(find.text('منى عبد الرحمن').first);
    await tester.pumpAndSettle();

    expect(find.byType(D1ManagerBookingDetailScreen), findsOneWidget);
    // والفعل موجود جوه: تأكيد وإلغاء.
    expect(find.text('أكّد الحجز'), findsOneWidget);
    expect(find.text('ألغي الحجز'), findsOneWidget);
  });

  testWidgets('الحجز الملغي مفيش فيه أزرار', (tester) async {
    await pumpStaffScreen(
        tester, const D1ManagerBookingDetailScreen(bookingId: 'b-3'),
        overrides: sampleOverrides(), size: phoneSize);

    expect(find.text('أكّد الحجز'), findsNothing);
    expect(find.text('ألغي الحجز'), findsNothing);
  });
}

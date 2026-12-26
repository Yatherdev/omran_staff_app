// الموبايل: الشريط دراور من زرار في الهيدر، والمحتوى واخد الشاشة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_screen.dart';
import 'package:omran_staff/directions/d2_pipeline/d2_pipeline_screen.dart';
import 'package:omran_staff/presentation/staff/auth/acting_role.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);

StaffSession _owner() => StaffSession(
      userId: 'u-1',
      fullName: 'أحمد ياسر',
      email: 'a@b.c',
      employeeCode: 'OM-1',
      roles: const ['owner'],
      area: 'manager',
      phone: '0100',
      permissions: const {
        'view_all_orders',
        'view_all_customers',
        'view_financials',
        'view_margin',
        'assign_expert',
        'manage_staff',
        'manage_permissions',
        'issue_quote',
        'record_payment',
        'confirm_booking',
        'complete_booking',
        'close_order',
      },
    );

List<Override> _overrides() => [
      employeeOrdersProvider.overrideWith((ref) async => <EmployeeOrder>[]),
      managerBookingsProvider
          .overrideWith((ref) async => <Map<String, dynamic>>[]),
      managerTasksProvider
          .overrideWith((ref) async => <Map<String, dynamic>>[]),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الموبايل: المحتوى كامل والدروار مقفول', (tester) async {
    await pumpStaffScreen(tester, D2PipelineScreen(session: _owner()),
        size: phone390, overrides: _overrides());

    // المحتوى واخد الشاشة: عنوان المسار ظاهر.
    expect(find.textContaining('مسار الطلبات'), findsOneWidget);
    // الدروار مقفول: أسماء الأقسام مش على الشاشة.
    expect(find.text('تبديل الدور'), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);

    await expectStaffGolden(tester, 'd1_phone_drawer_closed', dir: 'goldens_d1');
  });

  testWidgets('الموبايل: الدروار مفتوح بالأقسام والسويتش', (tester) async {
    await pumpStaffScreen(tester, D2PipelineScreen(session: _owner()),
        size: phone390, overrides: _overrides());

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('تبديل الدور'), findsOneWidget);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('الحجوزات'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_phone_drawer_open', dir: 'goldens_d1');
  });

  testWidgets('الموبايل: المالك جوه دور — السطر والزرار في الدروار',
      (tester) async {
    // صلاحيات النجار بالظبط: مالوش manage_staff، وبرضه لازم يشوف طريق الرجوع.
    final owner = StaffSession(
      userId: 'u-1',
      fullName: 'أحمد ياسر',
      email: 'a@b.c',
      employeeCode: 'OM-1',
      roles: const ['owner'],
      area: 'manager',
      phone: '0100',
      permissions: const {
        'view_own_queue',
        'manage_production',
        'transition_order_stage',
        'publish_stage_photos',
      },
    );
    await pumpStaffScreen(tester, D2PipelineScreen(session: owner),
        size: phone390,
        overrides: [
          ..._overrides(),
          actingRoleProvider.overrideWith((ref) => 'production'),
        ]);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('شغّال بدور: النجار'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_owner_switch_phone',
        dir: 'goldens_d1');
  });

  testWidgets('الموبايل: شاشة الطلب كاملة العرض', (tester) async {
    await pumpStaffScreen(tester, const D1OrderScreen(orderId: 'r-1'),
        size: phone390, overrides: sampleOverrides());
    await expectStaffGolden(tester, 'd1_phone_order', dir: 'goldens_d1');
  });

  testWidgets('الموبايل: شاشة عرض السعر كاملة العرض', (tester) async {
    await pumpStaffScreen(tester, const D1QuoteScreen(orderId: 'r-1'),
        size: phone390, overrides: sampleOverrides());
    await expectStaffGolden(tester, 'd1_phone_quote', dir: 'goldens_d1');
  });
}

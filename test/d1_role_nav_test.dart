// الشريط الجانبي لكل دور: الأقسام اللي من حقه بس.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d2_pipeline/d2_pipeline_screen.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';

import 'support/staff_harness.dart';

const Size land = Size(1024, 768);

StaffSession _session({
  required String area,
  required String role,
  required Set<String> permissions,
}) =>
    StaffSession(
      userId: 'u-$role',
      fullName: 'موظف تجربة',
      email: '$role@omran.test',
      employeeCode: 'OM-9',
      roles: [role],
      area: area,
      phone: '01000000000',
      permissions: permissions,
    );

const _expertPermissions = {
  'view_own_queue',
  'review_order',
  'request_inspection',
  'close_order',
  'confirm_booking',
  'reschedule_booking',
  'cancel_booking',
  'complete_booking',
  'issue_quote',
  'edit_quote',
  'send_quote',
  'approve_discount',
  'view_margin',
  'record_payment',
  'approve_payment_proof',
  'delivery_outstanding',
  'manage_warranty',
  'manage_contracts',
  'handle_complaints',
};

const _carpenterPermissions = {
  'view_own_queue',
  'manage_production',
  'transition_order_stage',
  'publish_stage_photos',
};

List<Override> _overrides() => [
      employeeOrdersProvider.overrideWith((ref) async => <EmployeeOrder>[]),
      managerBookingsProvider.overrideWith((ref) async => <Map<String, dynamic>>[]),
      managerTasksProvider.overrideWith((ref) async => <Map<String, dynamic>>[]),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('الشريط عند الخبير', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
            area: 'employee',
            role: 'expert',
            permissions: _expertPermissions),
      ),
      size: land,
      overrides: _overrides(),
    );

    // اللي من حقه.
    expect(find.text('الطلبات'), findsWidgets);
    expect(find.text('الحجوزات'), findsOneWidget);
    expect(find.text('الفلوس'), findsWidgets);
    expect(find.text('الشكاوى'), findsWidgets);
    expect(find.text('طلبات التحقق'), findsOneWidget);
    // اللي مش من حقه.
    expect(find.text('الإنتاج'), findsNothing);
    expect(find.text('الكتالوج'), findsNothing);
    expect(find.text('المصنّعين'), findsNothing);
    expect(find.text('الصلاحيات'), findsNothing);

    await expectStaffGolden(tester, 'd1_nav_expert', dir: 'goldens_d1');
  });

  testWidgets('الشريط عند النجار', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
            area: 'production',
            role: 'carpenter',
            permissions: _carpenterPermissions),
      ),
      size: land,
      overrides: _overrides(),
    );

    // اللي من حقه.
    expect(find.text('الإنتاج'), findsOneWidget);
    expect(find.text('حجوزات المعاينة'), findsOneWidget);
    expect(find.text('المهام'), findsOneWidget);
    // اللي مش من حقه.
    expect(find.text('الحجوزات'), findsNothing);
    expect(find.text('الفلوس'), findsNothing);
    expect(find.text('الشكاوى'), findsNothing);
    expect(find.text('الكتالوج'), findsNothing);
    expect(find.text('الصلاحيات'), findsNothing);

    await expectStaffGolden(tester, 'd1_nav_carpenter', dir: 'goldens_d1');
  });

  testWidgets('الشريط عند الإدارة: مفيش سويتش دور', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
          area: 'manager',
          role: 'management',
          permissions: const {
            'view_all_orders',
            'view_all_customers',
            'view_financials',
            'view_margin',
            'assign_expert',
            'manage_staff',
            'manage_permissions',
          },
        ),
      ),
      size: land,
      overrides: _overrides(),
    );

    // الإدارة بتشوف الكل قراءة + التوزيع والموظفين.
    expect(find.text('العملاء'), findsOneWidget);
    // سويتش الدور للمالك بس — الإدارة مالهاش زرار تبديل.
    expect(find.text('تبديل الدور'), findsNothing);
    // الصلاحيات تحت — بننزل ليها في الشريط (الشريط بيتسكرول).
    await tester.drag(find.byType(ListView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(find.text('الصلاحيات'), findsOneWidget);
    // ومش من حقه الأفعال التنفيذية.
    expect(find.text('طلبات التحقق'), findsNothing);
    expect(find.text('الشكاوى'), findsNothing);

    await expectStaffGolden(tester, 'd1_nav_manager', dir: 'goldens_d1');
  });
}

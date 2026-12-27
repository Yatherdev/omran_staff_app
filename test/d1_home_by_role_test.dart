// الرئيسية حسب الدور: كل دور بيشوف كارته وأرقامه وطوابيره هو بس.
//
// الصور دي هي اللي بتثبت إن مفيش كارته بتخص دور تاني، وإن الأقسام الفاضية
// مابتظهرش أصلاً.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d2_pipeline/d2_pipeline_screen.dart';
import 'package:omran_staff/presentation/staff/auth/acting_role.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);
const Size tablet1024 = Size(1024, 768);

StaffSession _session({
  required List<String> roles,
  required String area,
  required Set<String> permissions,
}) =>
    StaffSession(
      userId: 'u-1',
      fullName: 'أحمد ياسر',
      email: 'ahmed@omran.test',
      employeeCode: 'OM-1',
      roles: roles,
      area: area,
      phone: '01000000000',
      permissions: permissions,
    );

const _expertPerms = {
  'view_own_queue',
  'review_order',
  'request_inspection',
  'issue_quote',
  'edit_quote',
  'send_quote',
  'confirm_booking',
  'complete_booking',
};
const _carpenterPerms = {
  'view_own_queue',
  'manage_production',
  'transition_order_stage',
  'publish_stage_photos',
};
const _resourcesPerms = {
  'view_own_queue',
  'manage_catalog',
  'manage_manufacturers',
};
const _managementPerms = {
  'view_all_orders',
  'view_all_customers',
  'view_financials',
  'view_margin',
  'assign_expert',
  'manage_staff',
  'manage_permissions',
};

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  Future<void> pump(
    WidgetTester tester,
    StaffSession session, {
    Size size = tablet1024,
    String? acting,
  }) =>
      pumpStaffScreen(
        tester,
        D2PipelineScreen(session: session),
        size: size,
        overrides: [
          ...sampleOverrides(),
          if (acting != null) actingRoleProvider.overrideWith((ref) => acting),
        ],
      );

  testWidgets('الرئيسية عند الخبير', (tester) async {
    await pump(
      tester,
      _session(roles: const ['expert'], area: 'employee', permissions: _expertPerms),
    );
    expect(find.textContaining('شغلي النهاردة', findRichText: true), findsOneWidget);
    // مالوش علاقة بمسار الطلبات الكامل ولا أرقام الإدارة.
    expect(find.textContaining('مسار الطلبات', findRichText: true), findsNothing);
    expect(find.text('المصنّعين'), findsNothing);
    expect(find.text('مستني مراجعتك'), findsOneWidget);
    await expectStaffGolden(tester, 'd1_home_expert', dir: 'goldens_d1');
  });

  testWidgets('الرئيسية عند النجار', (tester) async {
    await pump(
      tester,
      _session(
          roles: const ['carpenter'],
          area: 'production',
          permissions: _carpenterPerms),
    );
    expect(find.textContaining('الورشة النهاردة', findRichText: true), findsOneWidget);
    expect(find.textContaining('مسار الطلبات', findRichText: true), findsNothing);
    expect(find.text('أوامر في التنفيذ'), findsOneWidget);
    await expectStaffGolden(tester, 'd1_home_carpenter', dir: 'goldens_d1');
  });

  testWidgets('الرئيسية عند الموارد', (tester) async {
    await pump(
      tester,
      _session(
          roles: const ['resources'],
          area: 'resources',
          permissions: _resourcesPerms),
    );
    expect(find.textContaining('الكتالوج', findRichText: true), findsWidgets);
    expect(find.text('المصنّعين'), findsWidgets);
    expect(find.textContaining('مسار الطلبات', findRichText: true), findsNothing);
    expect(find.text('مستني مراجعتك'), findsNothing);
    await expectStaffGolden(tester, 'd1_home_resources', dir: 'goldens_d1');
  });

  testWidgets('الرئيسية عند الإدارة', (tester) async {
    await pump(
      tester,
      _session(
          roles: const ['management'],
          area: 'manager',
          permissions: _managementPerms),
    );
    expect(find.textContaining('مسار الطلبات', findRichText: true), findsOneWidget);
    expect(find.textContaining('شغلي النهاردة', findRichText: true), findsNothing);
    await expectStaffGolden(tester, 'd1_home_manager', dir: 'goldens_d1');
  });

  testWidgets('المالك لما يبدّل لدور النجار: رئيسية النجار', (tester) async {
    await pump(
      tester,
      _session(
          roles: const ['owner'],
          area: 'manager',
          permissions: const {'view_all_orders'}),
      acting: 'production',
    );
    expect(find.textContaining('الورشة النهاردة', findRichText: true), findsOneWidget);
    expect(find.textContaining('مسار الطلبات', findRichText: true), findsNothing);
  });

  testWidgets('الرئيسية عند الخبير على الموبايل', (tester) async {
    await pump(
      tester,
      _session(roles: const ['expert'], area: 'employee', permissions: _expertPerms),
      size: phone390,
    );
    await expectStaffGolden(tester, 'd1_home_phone', dir: 'goldens_d1');
  });
}

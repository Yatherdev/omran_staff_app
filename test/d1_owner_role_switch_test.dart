// سويتش الدور: للمالك بس، وبيبان له دايماً حتى وهو جوه دور.
//
// الفجوة اللي بيحلها: الزرار كان متقيّد بالصلاحيات، فاللي واقف جوه دور مالوش
// manage_staff كان بيقعد محبوس — الشاشات ناقصة ومفيش طريق رجوع. القرار
// دلوقتي بأدواره الأساسية: مالك = الزرار ظاهر، أي دور تاني = مفيش زرار.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_states.dart';
import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';
import 'package:omran_staff/directions/d1_queue/manager_role_switch_screen.dart';
import 'package:omran_staff/directions/d2_pipeline/d2_pipeline_screen.dart';
import 'package:omran_staff/presentation/staff/auth/acting_role.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/staff_scaffold.dart';
import 'package:omran_staff/presentation/staff/staff_toast.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);
const Size tablet1024 = Size(1024, 768);

/// صلاحيات دور النجار بالظبط — اللي المالك بيبقى واقف عليها لما يبدّل.
const _carpenter = {
  'view_own_queue',
  'manage_production',
  'transition_order_stage',
  'publish_stage_photos',
};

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

List<Override> _overrides({String? acting}) => [
      employeeOrdersProvider.overrideWith((ref) async => <EmployeeOrder>[]),
      managerBookingsProvider
          .overrideWith((ref) async => <Map<String, dynamic>>[]),
      managerTasksProvider
          .overrideWith((ref) async => <Map<String, dynamic>>[]),
      if (acting != null) actingRoleProvider.overrideWith((ref) => acting),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('المالك: سويتش الدور ظاهر وهو واقف جوه دور النجار (تابلت)',
      (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
          roles: const ['owner'],
          area: 'manager',
          permissions: _carpenter,
        ),
      ),
      size: tablet1024,
      overrides: _overrides(acting: 'production'),
    );

    // السطر بيقول هو واقف في أنهي دور، والزرار موجود.
    expect(find.text('شغّال بدور: النجار'), findsOneWidget);
    expect(find.text('تبديل الدور'), findsNothing);

    await expectStaffGolden(tester, 'd1_owner_switch_tablet',
        dir: 'goldens_d1');
  });

  testWidgets('المالك من غير دور: الزرار بيقول تبديل الدور', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
          roles: const ['owner'],
          area: 'manager',
          permissions: _carpenter,
        ),
      ),
      size: tablet1024,
      overrides: _overrides(),
    );

    expect(find.text('تبديل الدور'), findsOneWidget);
  });

  testWidgets('الإدارة: مفيش سويتش نهائي', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
          roles: const ['management'],
          area: 'manager',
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
      size: tablet1024,
      overrides: _overrides(),
    );

    expect(find.text('تبديل الدور'), findsNothing);
    expect(find.textContaining('شغّال بدور'), findsNothing);
  });

  testWidgets('النجار: مفيش سويتش نهائي', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(
        session: _session(
          roles: const ['carpenter'],
          area: 'production',
          permissions: _carpenter,
        ),
      ),
      size: tablet1024,
      overrides: _overrides(),
    );

    expect(find.text('تبديل الدور'), findsNothing);
    expect(find.textContaining('شغّال بدور'), findsNothing);
  });

  testWidgets('شاشة التبديل: سطر الدور وزرار رجوع لمالك (موبايل)',
      (tester) async {
    final session = _session(
      roles: const ['owner'],
      area: 'manager',
      permissions: _carpenter,
    );
    await pumpStaffScreen(
      tester,
      const D1ManagerRoleSwitchScreen(),
      size: phone390,
      overrides: [
        staffSessionProvider.overrideWith((ref) async => session),
        actingRoleProvider.overrideWith((ref) => 'production'),
      ],
    );

    expect(find.text('إنت شغّال بدور: النجار'), findsOneWidget);
    expect(find.text('رجوع لمالك'), findsOneWidget);
    // الأدوار الأربعة كلها معروضة تحت.
    expect(find.text('الخبير'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_switch_screen_phone',
        dir: 'goldens_d1');
  });

  testWidgets('شاشة التبديل: نفس الحاجة على التابلت', (tester) async {
    final session = _session(
      roles: const ['owner'],
      area: 'manager',
      permissions: _carpenter,
    );
    await pumpStaffScreen(
      tester,
      const D1ManagerRoleSwitchScreen(),
      size: tablet1024,
      overrides: [
        staffSessionProvider.overrideWith((ref) async => session),
        actingRoleProvider.overrideWith((ref) => 'production'),
      ],
    );

    expect(find.text('إنت شغّال بدور: النجار'), findsOneWidget);
    expect(find.text('رجوع لمالك'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_switch_screen_tablet',
        dir: 'goldens_d1');
  });

  testWidgets('شاشة التبديل: مقفولة على غير المالك', (tester) async {
    final session = _session(
      roles: const ['management'],
      area: 'manager',
      permissions: const {'view_all_orders', 'manage_staff'},
    );
    await pumpStaffScreen(
      tester,
      const D1ManagerRoleSwitchScreen(),
      size: tablet1024,
      overrides: [
        staffSessionProvider.overrideWith((ref) async => session),
      ],
    );

    expect(find.text('الشاشة دي للمالك'), findsOneWidget);
    expect(find.text('رجوع لمالك'), findsNothing);
  });

  testWidgets('وضع التطوير: الخطأ الحقيقي بيظهر تحت الرسالة', (tester) async {
    await pumpStaffScreen(
      tester,
      D1Scaffold(
        appBar: const StaffAppBar(title: 'الطلبات', subtitle: 'طابور الشغل'),
        body: D1Error(
          message: staffErrorMessage(
            StateError('staff_board raised: forbidden'),
          ),
          detail: staffErrorDetail(
            StateError('staff_board raised: forbidden'),
          ),
          onRetry: () {},
        ),
      ),
      size: phone390,
    );

    expect(find.textContaining('staff_board raised: forbidden'), findsOneWidget);

    await expectStaffGolden(tester, 'd1_error_detail', dir: 'goldens_d1');
  });
}

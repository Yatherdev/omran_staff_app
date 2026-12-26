// فحص بصري لشاشة اتجاه ٢ بالكود الحقيقي (مش الهارنيس) — بيانات ثابتة في
// الاختبار بس، عشان الصورة تتقارن بالتصميم المعتمد.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d2_pipeline/d2_pipeline_screen.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';

import 'support/staff_harness.dart';

EmployeeOrder _order(
  String number,
  String customer,
  String status,
  double total,
  int daysAgo, {
  bool late = false,
  int daysLate = 0,
}) {
  final now = DateTime.utc(2026, 12, 21, 12);
  return EmployeeOrder(
    id: 'id-$number',
    orderNumber: number,
    customerName: customer,
    categoryName: 'مطبخ',
    areaText: 'المعادي',
    sizeText: '٣×٤',
    total: total,
    paid: 0,
    status: status,
    stageLabel: '',
    lastMessage: '',
    lastMessageAt: null,
    isLate: late,
    daysLate: daysLate,
    staffFirstActionAt: null,
    createdAt: now.subtract(Duration(days: daysAgo)),
  );
}

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final orders = <EmployeeOrder>[
    _order('OM-001149', 'منى عبد الرحمن', 'quoted', 84000, 3),
    _order('OM-001132', 'سيد فتحي', 'in_review', 0, 2, late: true, daysLate: 2),
    _order('OM-001178', 'هدى شريف', 'submitted', 0, 1, late: true, daysLate: 1),
    _order('OM-001166', 'مصطفى كامل', 'awaiting_contract', 156000, 5),
    _order('OM-001184', 'أحمد سيد', 'submitted', 33600, 0),
    _order('OM-001171', 'كريم عادل', 'quoted', 120000, 3),
    _order('OM-001190', 'سلمى مجدي', 'in_production', 88000, 12),
    _order('OM-001193', 'طارق سمير', 'ready_for_delivery', 45000, 4),
    _order('OM-001201', 'نور حسن', 'verification_requested', 0, 2),
    _order('OM-001205', 'عمرو زكي', 'awaiting_customer', 62000, 4),
  ];

  final bookings = <Map<String, dynamic>>[
    {
      'id': 'b1',
      'kind': 'inspection',
      'status': 'requested',
      'scheduled_at': '2026-12-21T16:00:00Z',
      'order_number': 'OM-001178',
      'customer_name': 'هدى شريف',
    },
    {
      'id': 'b2',
      'kind': 'inspection',
      'status': 'requested',
      'scheduled_at': '2026-12-22T11:00:00Z',
      'order_number': 'OM-001193',
      'customer_name': 'طارق سمير',
    },
  ];

  final tasks = <Map<String, dynamic>>[
    {
      'title': 'قص وتجميع خزائن المطبخ',
      'status': 'open',
      'order_number': 'OM-001190',
      'due_at': '2026-12-21T14:00:00Z',
    },
    {
      'title': 'تركيب باب الدريسنج',
      'status': 'open',
      'order_number': 'OM-001166',
      'due_at': '2026-12-19T10:00:00Z',
    },
  ];

  final session = StaffSession(
    userId: 'u-1',
    fullName: 'أحمد ياسر',
    email: 'ahmed@omran.test',
    employeeCode: 'OM-1',
    roles: const ['owner'],
    area: 'manager',
    phone: '01000000000',
    permissions: const {
      'view_margin',
      'view_financials',
      'manage_staff',
      'view_all_customers',
    },
    permissionsLoaded: true,
  );

  testWidgets('اتجاه ٢ — أفقي', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(session: session),
      size: const Size(1024, 768),
      overrides: [
        employeeOrdersProvider.overrideWith((ref) async => orders),
        managerBookingsProvider.overrideWith((ref) async => bookings),
        managerTasksProvider.overrideWith((ref) async => tasks),
      ],
    );
    await expectStaffGolden(tester, 'd2_real_land', dir: 'goldens_design');
  });

  testWidgets('اتجاه ٢ — رأسي', (tester) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(session: session),
      size: const Size(768, 1024),
      overrides: [
        employeeOrdersProvider.overrideWith((ref) async => orders),
        managerBookingsProvider.overrideWith((ref) async => bookings),
        managerTasksProvider.overrideWith((ref) async => tasks),
      ],
    );
    await expectStaffGolden(tester, 'd2_real_port', dir: 'goldens_design');
  });
}

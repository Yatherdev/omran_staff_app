// بوابات الأدوار: العقود · تسجيل التسليم · إغلاق المهمة.
//
// الريندرز دي بتورّي كل دور بيشوف إيه بالظبط بعد القفل.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_contract_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_delivery_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_contract_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  // نفس مفاتيح المصفوفة الحقيقية لكل دور (role_permissions في القاعدة).
  final expert = staffSessionOf(
    area: 'employee',
    roles: const ['expert'],
    permissions: const {
      'issue_quote',
      'send_quote',
      'edit_quote',
      'manage_contracts',
      'record_payment',
      'close_order',
      'delivery_outstanding',
      'review_order',
      'view_margin',
      'view_all_orders',
      'view_own_queue',
    },
  );
  final management = staffSessionOf(
    area: 'manager',
    roles: const ['management'],
    permissions: const {
      'view_financials',
      'view_margin',
      'view_all_orders',
      'view_all_customers',
      'manage_staff',
      'manage_permissions',
      'assign_expert',
    },
  );
  final owner = staffSessionOf(
    area: 'manager',
    roles: const ['owner'],
    permissions: const {
      'manage_contracts',
      'view_financials',
      'issue_contract',
      'record_payment',
      'close_order',
      'manage_production',
      'review_order',
    },
  );
  final carpenter = staffSessionOf(
    area: 'production',
    roles: const ['carpenter'],
    permissions: const {
      'manage_production',
      'transition_order_stage',
      'publish_stage_photos',
      'review_order',
      'view_own_queue',
    },
  );
  final resources = staffSessionOf(
    area: 'resources',
    roles: const ['resources'],
    permissions: const {
      'manage_catalog',
      'manage_manufacturers',
      'view_own_queue',
    },
  );

  const phone = Size(390, 844);

  for (final (name, session, allowed) in [
    ('expert', expert, true),
    ('management', management, true),
    ('owner', owner, true),
    ('carpenter', carpenter, false),
    ('resources', resources, false),
  ]) {
    testWidgets('العقد — $name', (tester) async {
      await pumpStaffScreen(
        tester,
        const D1ContractScreen(orderId: 'r-1'),
        size: phone,
        overrides: sampleOverrides(session: session),
      );
      if (allowed) {
        expect(find.text('العقد مش متاح لدورك'), findsNothing);
      } else {
        expect(find.text('العقد مش متاح لدورك'), findsOneWidget);
      }
      await expectStaffGolden(tester, 'contract_role_$name', dir: 'goldens_d1');
    });
  }

  testWidgets('عقد المدير — carpenter مقفول', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerContractScreen(orderId: 'r-1'),
      size: phone,
      overrides: sampleOverrides(session: carpenter),
    );
    expect(find.text('العقد مش متاح لدورك'), findsOneWidget);
    await expectStaffGolden(
      tester,
      'manager_contract_role_carpenter',
      dir: 'goldens_d1',
    );
  });

  testWidgets('عقد المدير — management بيفتح', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerContractScreen(orderId: 'r-1'),
      size: phone,
      overrides: sampleOverrides(session: management),
    );
    expect(find.text('العقد مش متاح لدورك'), findsNothing);
    await expectStaffGolden(
      tester,
      'manager_contract_role_management',
      dir: 'goldens_d1',
    );
  });

  // التسليم: النجار بيسجّل، الخبير بيشوف بس.
  testWidgets('التسليم — الخبير عرض للبيانات', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1DeliveryScreen(orderId: 'r-1'),
      size: phone,
      overrides: [
        ...sampleOverrides(session: expert),
        employeeOrderDetailProvider.overrideWith(
          (ref, id) async => sampleOrderDetail(
            orderOverride: sampleOrder(
              id: 'r-1',
              number: 'OM-001164',
              status: 'delivered',
              total: 84000,
              paid: 84000,
            ),
          ),
        ),
        productionOrderProvider.overrideWith(
          (ref, id) async => {
            'order': {'order_number': 'OM-001164', 'status': 'delivered'},
            'customer_name': 'كريم سيد',
            'contract': {'delivery_date': '2026-12-24'},
            'stages': const [],
            'stage_names': const {},
            'items': const [],
            'drawings': const [],
            'delivered_by_name': 'محمود النجار',
            'delivery': {
              'id': 'd-1',
              'delivered_at': '2026-12-26',
              'outstanding_amount_egp': 0,
              'review_requested_at': null,
              'reviewed_by': null,
              'review_notes': null,
              'decided_by': null,
              'decision': null,
              'recorded_by': 'u-carpenter',
            },
          },
        ),
      ],
    );
    expect(find.text('سجّل التسليم'), findsNothing);
    expect(find.text('محمود النجار'), findsWidgets);
    expect(find.text('اقفل الطلب'), findsWidgets);
    await expectStaffGolden(
      tester,
      'delivery_expert_readonly',
      dir: 'goldens_d1',
    );
  });

  testWidgets('التسليم — النجار بيسجّل', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1DeliveryScreen(orderId: 'r-1'),
      size: phone,
      overrides: sampleOverrides(session: carpenter),
    );
    expect(find.text('التسليم بيسجّله النجار'), findsNothing);
    await expectStaffGolden(
      tester,
      'delivery_carpenter_record',
      dir: 'goldens_d1',
    );
  });
}

// مصفوفة الصلاحيات: الأقسام والصلاحيات والأعمدة، والمالك مقفول.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/manager_permissions_screen.dart';

import 'support/staff_harness.dart';

const Size phone390 = Size(390, 844);

Map<String, dynamic> sampleMatrix() => {
      'roles': ['owner', 'management', 'expert', 'carpenter', 'resources'],
      'defs': [
        {'permission': 'view_all_orders', 'section': 'الطلبات', 'label_ar': 'يشوف كل الطلبات', 'position': 10},
        {'permission': 'review_order', 'section': 'الطلبات', 'label_ar': 'يراجع الطلب', 'position': 30},
        {'permission': 'assign_expert', 'section': 'الطلبات', 'label_ar': 'يوزّع الخبير', 'position': 50},
        {'permission': 'confirm_booking', 'section': 'الحجوزات', 'label_ar': 'يأكد الميعاد', 'position': 70},
        {'permission': 'complete_booking', 'section': 'الحجوزات', 'label_ar': 'يتمّم الحجز', 'position': 100},
        {'permission': 'issue_quote', 'section': 'العروض', 'label_ar': 'يعمل عرض سعر', 'position': 110},
        {'permission': 'approve_discount', 'section': 'العروض', 'label_ar': 'يعتمد خصم', 'position': 140},
        {'permission': 'record_payment', 'section': 'الفلوس', 'label_ar': 'يسجّل دفعة', 'position': 170},
      ],
      'grants': {
        'expert': [
          'review_order',
          'confirm_booking',
          'complete_booking',
          'issue_quote',
          'approve_discount',
          'record_payment',
        ],
        'carpenter': <String>[],
        'resources': <String>[],
        'management': ['view_all_orders', 'assign_expert'],
        'owner': ['view_all_orders'],
      },
    };

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('المصفوفة: أقسام وأعمدة والمالك مقفول', (tester) async {
    await pumpStaffScreen(tester, const D1ManagerPermissionsScreen(),
        overrides: [
          ...sampleOverrides(),
          staffPermissionMatrixProvider
              .overrideWith((ref) async => sampleMatrix()),
        ],
        size: phone390);

    expect(find.text('الصلاحيات'), findsOneWidget);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('الحجوزات'), findsOneWidget);
    expect(find.text('يوزّع الخبير'), findsOneWidget);
    // المالك مقفول: قفل واحد على الأقل.
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    // الأزرار المفتوحة علامة صح.
    expect(find.byIcon(Icons.check), findsWidgets);

    await expectStaffGolden(tester, 'd1_permissions_matrix', dir: 'goldens_d1');
  });
}

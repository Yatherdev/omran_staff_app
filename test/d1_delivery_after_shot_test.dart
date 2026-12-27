// شاشة التسليم بعد ما التسليم يتسجل: المسار الكامل —
// طلب مراجعة المدير → ملاحظات المدير → قرار الموظف.
//
// الريندرز دي دليل بصري على المقاسين لكل حالة من التلاتة.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_delivery_screen.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';

import 'support/staff_harness.dart';

/// تسليم مسجّل — بنغيّر الحقول اللي بتحدد الحالة بس.
Map<String, dynamic> _deliveredOrder({
  String? decision,
  bool requested = true,
  bool reviewed = false,
  double outstanding = 12000,
  String notes = 'العميل وعد يحوّل الباقي الأسبوع الجاي',
  String reason = 'العميل استلم الشقة ومحتاج يخلص قبل السفر',
}) => {
  'order': {'order_number': 'OM-001164', 'status': 'delivered'},
  'customer_name': 'كريم سيد',
  'contract': {'delivery_date': '2026-12-24'},
  'stages': [
    {'id': 's-9', 'stage_key': 'handover', 'happened_on': '2026-12-26'},
  ],
  'stage_names': {'handover': 'التسليم'},
  'items': const [],
  'drawings': const [],
  'delivery': {
    'id': 'd-1',
    'delivered_at': '2026-12-26',
    'outstanding_amount_egp': outstanding,
    'review_requested_at': requested ? '2026-12-26T18:00:00Z' : null,
    'unpaid_reason': reason,
    'reviewed_by': reviewed ? 'p-manager' : null,
    'review_notes': reviewed ? notes : null,
    'decided_by': decision == null ? null : 'p-staff',
    'decision': decision,
  },
};

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final cases = <String, Map<String, dynamic>>{
    'waiting': _deliveredOrder(),
    'reviewed': _deliveredOrder(reviewed: true),
    'approved': _deliveredOrder(reviewed: true, decision: 'approved'),
  };

  for (final entry in cases.entries) {
    for (final (sizeName, size) in [
      ('phone', const Size(390, 844)),
      ('tablet', const Size(1024, 768)),
    ]) {
      testWidgets('التسليم بعد التسجيل — ${entry.key} — $sizeName', (
        tester,
      ) async {
        await pumpStaffScreen(
          tester,
          const D1DeliveryScreen(orderId: 'r-1'),
          size: size,
          overrides: [
            ...sampleOverrides(),
            employeeOrderDetailProvider.overrideWith(
              (ref, id) async => sampleOrderDetail(
                orderOverride: sampleOrder(
                  id: 'r-1',
                  number: 'OM-001164',
                  status: 'delivered',
                  total: 84000,
                  paid: 72000,
                ),
              ),
            ),
            productionOrderProvider.overrideWith(
              (ref, id) async => entry.value,
            ),
          ],
        );

        // ممنوع زرار تسجيل التسليم تاني بعد ما اتسجل.
        expect(find.text('سجّل التسليم'), findsNothing);
        expect(find.text('صوّر وسجّل'), findsNothing);

        if (entry.key == 'waiting') {
          expect(find.text('مستني مراجعة المدير'), findsWidgets);
        }
        if (entry.key == 'reviewed') {
          expect(find.text('ملاحظات المدير'), findsWidgets);
          expect(find.text('اعتمد التسليم'), findsWidgets);
          expect(find.text('ارفض'), findsWidgets);
        }
        if (entry.key == 'approved') {
          expect(find.text('التسليم اتقبل'), findsWidgets);
          expect(find.text('اعتمد التسليم'), findsNothing);
        }

        await expectStaffGolden(
          tester,
          'd1_delivery_after_${entry.key}_$sizeName',
          dir: 'goldens_d1',
        );
      });
    }
  }
}

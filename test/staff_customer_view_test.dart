import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/staff_customer_order_view.dart';

import 'support/screen_catalog.dart';
import 'support/staff_harness.dart';

Map<String, dynamic> _order({
  String status = 'quoted',
  Map<String, dynamic>? contract,
  Map<String, dynamic>? delivery,
  List<Map<String, dynamic>> payments = const [],
  Map<String, dynamic>? version,
  double total = 0,
}) =>
    {
      'order': {
        'order_number': 'OM-1042',
        'status': status,
        'rejection_reason': null,
      },
      'journey': {
        'level': 'balanced',
        'place_ready': 'ready',
        'budget_band': 'medium',
        'needs': ['مطبخ'],
        'priorities': ['سعر'],
      },
      'field_groups': const [],
      'photos': [
        {'id': 'p1'},
        {'id': 'p2'},
      ],
      'version': version ?? {'id': 'v1', 'status': 'sent', 'total': total},
      'quote_total': total,
      'paid': 0,
      'payments': payments,
      'contract': contract,
      'delivery': delivery,
    };

Widget _app(Map<String, dynamic> data) => ProviderScope(
      overrides: [
        managerOrderProvider('o1').overrideWith((ref) async => data),
      ],
      child: MaterialApp(
        theme: buildStaffTheme(
            const Sizes(width: 412, height: 844, scale: 1, textScale: 1)),
        home: const MediaQuery(
          data: MediaQueryData(size: Size(412, 3000)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: CustomerOrderViewScreen(orderId: 'o1'),
          ),
        ),
      ),
    );

void main() {
  group('حالة الطلب بكلام العميل', () {
    test('النصوص زي شاشة العميل', () {
      expect(customerStatusAr('submitted'), 'تم الإرسال');
      expect(customerStatusAr('in_review'), 'جاري المراجعة الفنية');
      expect(customerStatusAr('quoted'), 'عرض السعر جاهز');
      expect(customerStatusAr('ready_for_delivery'), 'جاهز للتسليم');
      expect(customerStatusAr('delivered'), 'اتسلّم');
    });

    test('حالة مش معروفة بتقع على قيد المتابعة', () {
      expect(customerStatusAr(null), 'قيد المتابعة');
      expect(customerStatusAr('something_new'), 'قيد المتابعة');
    });
  });

  group('شاشة اللي العميل شايفه', () {
    testWidgets('بتعرض رقم الطلب وحالته وعدد الصور', (tester) async {
      await tester.pumpWidget(_app(_order()));
      await tester.pumpAndSettle();
      expect(find.textContaining('طلب رقم OM-1042'), findsWidgets);
      expect(find.text('عرض السعر جاهز'), findsWidgets);
      expect(find.text('صور الطلب'), findsOneWidget);
    });

    testWidgets('الدفعات المطلوبة بتتجمع من الدفعات اللي لسه متدفعتش',
        (tester) async {
      await tester.pumpWidget(_app(_order(total: 10000, payments: [
        {'state': 'due', 'amount_egp': 4000},
        {'state': 'due', 'amount_egp': 1000},
        {'state': 'paid', 'amount_egp': 5000},
        {'state': 'cancelled', 'amount_egp': 700},
      ])));
      await tester.pumpAndSettle();
      expect(find.textContaining('٥٬٠٠٠'), findsWidgets);
    });

    testWidgets('من غير عقد ولا تسليم بتقول لسه', (tester) async {
      await tester.pumpWidget(_app(_order()));
      await tester.pumpAndSettle();
      expect(find.text('لسه مفيش عقد'), findsOneWidget);
      expect(find.text('لسه متسلّمش'), findsOneWidget);
    });

    testWidgets('العقد الموقّع والتسليم بيظهروا بالتاريخ', (tester) async {
      await tester.pumpWidget(_app(_order(
        status: 'delivered',
        contract: {
          'contract_number': 'C-77',
          'signed_at': '2026-12-01T10:00:00Z',
          'delivery_date': '2026-12-20',
          'warranty_months': 24,
        },
        delivery: {
          'delivered_at': '2026-12-19T09:00:00Z',
          'warranty_start': '2026-12-19T09:00:00Z',
          'rating': 5,
        },
      )));
      await tester.pumpAndSettle();
      expect(find.text('موقّع'), findsOneWidget);
      expect(find.text('C-77'), findsOneWidget);
      expect(find.textContaining('اتسلّم'), findsWidgets);
      expect(find.text('★ 5'), findsOneWidget);
      expect(find.textContaining('T09:00:00'), findsNothing);
    });
  });

  testWidgets('طلبات سابقة بتظهر بالعدد', (tester) async {
    await pumpStaffScreen(tester, staffScreenCatalog()['employee_customer']!,
        overrides: [
          ...sampleOverrides(),
          customerPriorOrdersProvider.overrideWith((ref, key) async => 3),
        ],
        size: tabletSize);
    expect(find.text('٣ طلبات'), findsOneWidget);
    expect(find.text('—'), findsNothing);
  });

  testWidgets('عميل أول مرة: مفيش', (tester) async {
    await pumpStaffScreen(tester, staffScreenCatalog()['employee_customer']!,
        overrides: [
          ...sampleOverrides(),
          customerPriorOrdersProvider.overrideWith((ref, key) async => 0),
        ],
        size: tabletSize);
    expect(find.text('مفيش'), findsOneWidget);
  });
}

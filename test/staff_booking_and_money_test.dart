import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/presentation/staff/manager/manager_bookings_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_contract_screens.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/staff_money_rules.dart';

final _bookings = <Map<String, dynamic>>[
  {
    'id': 'b1',
    'kind': 'measure',
    'status': 'requested',
    'scheduled_at': '2026-12-21T11:00:00Z',
    'customer_name': 'منى',
    'phone': '01000000000',
    'order_number': 'OM-2001',
  },
];

Widget _app({required bool readOnly}) => ProviderScope(
      overrides: [
        managerBookingsProvider.overrideWith((ref) async => _bookings),
      ],
      child: MaterialApp(
        theme: buildStaffTheme(
            const Sizes(width: 412, height: 2000, scale: 1, textScale: 1)),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(412, 2000)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ManagerBookingDetailScreen(
              bookingId: 'b1',
              readOnly: readOnly,
            ),
          ),
        ),
      ),
    );

void main() {
  group('فلوس الطلب على أكتر من أوضة', () {
    test('الإجمالي مجموع نسخ العروض الحالية', () {
      final quotes = [
        {'current_version_id': 'v1'},
        {'current_version_id': 'v2'},
      ];
      final versions = [
        {'id': 'v1', 'total': 12000},
        {'id': 'v2', 'total': 8000},
        {'id': 'v3', 'total': 99999},
      ];
      expect(sumCurrentVersionTotals(quotes, versions), 20000);
    });

    test('عرض من غير نسخة حالية مش بيفسد المجموع', () {
      final quotes = [
        {'current_version_id': 'v1'},
        {'current_version_id': null},
      ];
      expect(sumCurrentVersionTotals(quotes, [
        {'id': 'v1', 'total': 5000},
      ]), 5000);
    });

    test('مفيش عروض يعني صفر', () {
      expect(sumCurrentVersionTotals(const [], const []), 0);
    });

    test('المطلوب دفعه بيستثني المدفوع والملغي', () {
      expect(
        unpaidTotal([
          {'state': 'due', 'amount_egp': 4000},
          {'state': 'paid', 'amount_egp': 5000},
          {'state': 'cancelled', 'amount_egp': 700},
        ]),
        4000,
      );
    });
  });

  group('حجز · التفاصيل', () {
    testWidgets('المدير بيقرا بس — مفيش زرار تأكيد', (tester) async {
      await tester.pumpWidget(_app(readOnly: true));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد الحجز'), findsNothing);
      expect(find.textContaining('من شاشة الموظف'), findsOneWidget);
    });

    testWidgets('الموظف بيأكد الحجز المطلوب', (tester) async {
      await tester.pumpWidget(_app(readOnly: false));
      await tester.pumpAndSettle();
      expect(find.text('تأكيد الحجز'), findsOneWidget);
    });
  });

  group('شاشة العقد', () {
    Widget app(Map<String, dynamic> data) => ProviderScope(
          overrides: [
            managerOrderProvider('o1').overrideWith((ref) async => data),
          ],
          child: MaterialApp(
            theme: buildStaffTheme(
                const Sizes(width: 412, height: 2000, scale: 1, textScale: 1)),
            home: const MediaQuery(
              data: MediaQueryData(size: Size(412, 2000)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ManagerContractScreen(orderId: 'o1'),
              ),
            ),
          ),
        );

    testWidgets('أرقام العقد من العقد نفسه', (tester) async {
      await tester.pumpWidget(app({
        'order': {'order_number': 'OM-1', 'warranty_months': 24},
        'contract': {
          'contract_number': 'C-1',
          'total_egp': 100000,
          'deposit_egp': 40000,
          'balance_egp': 60000,
        },
      }));
      await tester.pump();

      expect(find.textContaining('١٠٠٬٠٠٠'), findsWidgets);
      expect(find.textContaining('٤٠٬٠٠٠'), findsWidgets);
      expect(find.textContaining('٦٠٬٠٠٠'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('من غير عقد الأرقام تظهر شرطة مش حساب', (tester) async {
      await tester.pumpWidget(app({
        'order': {'order_number': 'OM-1'},
        'quote_total': 90000,
        'contract': null,
      }));
      await tester.pump();

      expect(find.textContaining('٩٠٬٠٠٠'), findsNothing);
      expect(find.textContaining('٣٦٬٠٠٠'), findsNothing);
      expect(find.text('قيمة العقد'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

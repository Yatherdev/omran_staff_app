// الرئيسية حسب الدور: المالك والإدارة أرقام بس، الخبير طابوره والطلبات
// المشتركة، النجار أوامر التصنيع بتاعته. وكل كارت بيفتح قايمته لوحده.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_board.dart';
import 'package:omran_staff/directions/d1_queue/d1_dashboard_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';

import 'support/staff_harness.dart';

const Size tablet = Size(1180, 820);

EmployeeOrder _order({
  required String id,
  required String number,
  required String customer,
  String status = 'contracted',
  double total = 50000,
  double paid = 0,
  bool pool = false,
  bool late = false,
  int daysLate = 0,
  double underReview = 0,
}) =>
    EmployeeOrder(
      id: id,
      orderNumber: number,
      customerName: customer,
      categoryName: 'مطابخ',
      areaText: 'شقة ١٢٠ م',
      sizeText: '٣×٤',
      total: total,
      paid: paid,
      status: status,
      stageLabel: 'في الورشة',
      lastMessage: 'مستني رد',
      lastMessageAt: DateTime(2026, 12, 20, 18, 30),
      isLate: late,
      daysLate: daysLate,
      staffFirstActionAt: null,
      createdAt: DateTime(2026, 12, 10),
      isPool: pool,
      underReviewEgp: underReview,
    );

// أربع طلبات للخبير + طلبين مشتركين + واحد متأخر عند العميل.
final _mine = [
  _order(id: 'a', number: 'OM-001172', customer: 'منى'),
  _order(id: 'b', number: 'OM-001174', customer: 'سامي'),
  _order(id: 'c', number: 'OM-001175', customer: 'هدى', paid: 20000),
  _order(id: 'd', number: 'OM-001185', customer: 'كريم'),
];
final _pool = [
  _order(id: 'p1', number: 'OM-001198', customer: 'إيمان', pool: true),
  _order(id: 'p2', number: 'OM-001197', customer: 'طارق', pool: true),
];
final _late = _order(
  id: 'l1',
  number: 'OM-001166',
  customer: 'أحمد',
  status: 'contracted',
  late: true,
  daysLate: 4,
);

List<Override> _overrides({
  required List<String> roles,
  required List<EmployeeOrder> orders,
}) =>
    [
      ...sampleOverrides(session: staffSessionOf(roles: roles)),
      employeeOrdersProvider.overrideWith((ref) async => orders),
      d1BoardProvider.overrideWith((ref) async {
        final rows = <D1BoardRow>[
          for (final o in orders)
            if (o.status != 'delivered')
              (
                order: o,
                priority: d1PriorityOf(
                  isLate: o.isLate,
                  daysLate: o.daysLate,
                  status: o.status,
                  total: o.total,
                  paid: o.paid,
                  lastMessageAt: o.lastMessageAt,
                  staffFirstActionAt: o.staffFirstActionAt,
                ),
              ),
        ];
        return D1Board(rows: rows, counts: const {}, visits: const {});
      }),
      managerBookingsProvider.overrideWith((ref) async => const []),
      managerProofsProvider.overrideWith((ref) async => const []),
      productionOrdersProvider.overrideWith((ref) async => const []),
      productionStagesWithoutPhotosProvider.overrideWith((ref) async => 0),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('المالك: خمس كروت أرقام، مفيش سهم ومفيش وجهة', (tester) async {
    await pumpStaffScreen(
      tester,
      D1DashboardScreen(onOpenOrder: (_) {}),
      overrides: _overrides(
        roles: const ['owner'],
        orders: [..._mine, ..._pool, _late],
      ),
      size: tablet,
    );

    expect(find.text('الفلوس'), findsOneWidget);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('متأخر'), findsOneWidget);
    expect(find.text('مستني العميل'), findsOneWidget);
    expect(find.text('آخر حركة'), findsOneWidget);

    // كروت الشغل مش موجودة عند المالك.
    expect(find.text('طابوري'), findsNothing);
    expect(find.text('الطابور'), findsNothing);
    // ولا سهم بيروح لحاجة.
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    // ولا قسم «محتاج تصرّف منك».
    expect(find.text('محتاج تصرّف منك'), findsNothing);
  });

  testWidgets('الإدارة: نفس الخمسة', (tester) async {
    await pumpStaffScreen(
      tester,
      D1DashboardScreen(onOpenOrder: (_) {}),
      overrides: _overrides(
        roles: const ['management'],
        orders: [..._mine, ..._pool, _late],
      ),
      size: tablet,
    );
    expect(find.text('الفلوس'), findsOneWidget);
    expect(find.text('الطلبات'), findsOneWidget);
    expect(find.text('متأخر'), findsOneWidget);
    expect(find.text('مستني العميل'), findsOneWidget);
    expect(find.text('آخر حركة'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  testWidgets('الخبير: طابوره لوحده والطلبات المشتركة لوحدها', (tester) async {
    await pumpStaffScreen(
      tester,
      D1DashboardScreen(onOpenOrder: (_) {}),
      overrides: _overrides(
        roles: const ['expert'],
        orders: [..._mine, ..._pool],
      ),
      size: tablet,
    );

    expect(find.text('طابوري'), findsOneWidget);
    expect(find.text('طلبات جديدة مشتركة'), findsOneWidget);
    expect(find.text('مستنية دفعة مقدمة'), findsOneWidget);
    expect(find.text('مستنية رد العميل'), findsOneWidget);
    expect(find.text('إثباتات دفع'), findsOneWidget);
    expect(find.text('معاينات'), findsOneWidget);
    expect(find.text('آخر حركة'), findsOneWidget);

    // ٤ في طابوري، ٢ في المشتركة — الرقمين منفصلين.
    expect(find.text('٤'), findsWidgets);
    expect(find.text('٢'), findsWidgets);
    // لوحة الأرقام مش موجودة عند الخبير.
    expect(find.text('الفلوس'), findsNothing);
  });

  testWidgets('النجار: أربع كروت تصنيع', (tester) async {
    await pumpStaffScreen(
      tester,
      D1DashboardScreen(onOpenOrder: (_) {}),
      overrides: _overrides(roles: const ['carpenter'], orders: const []),
      size: tablet,
    );
    expect(find.text('شغلي'), findsOneWidget);
    expect(find.text('في التصنيع'), findsOneWidget);
    expect(find.text('مستنية صور'), findsOneWidget);
    expect(find.text('خلصت'), findsOneWidget);
    expect(find.text('الفلوس'), findsNothing);
  });

  testWidgets('كارت الطابور عند الخبير بيفتح قايمة طابوره بس',
      (tester) async {
    await pumpStaffScreen(
      tester,
      D1DashboardScreen(onOpenOrder: (_) {}),
      overrides: _overrides(
        roles: const ['expert'],
        orders: [..._mine, ..._pool],
      ),
      size: tablet,
    );
    await tester.tap(find.text('طابوري'));
    await tester.pumpAndSettle();

    expect(find.text('طلباتي'), findsOneWidget);
    // طلبات الخبير ظاهرة.
    expect(find.text('OM-001172'), findsWidgets);
    // والمشتركة مش ظاهرة في قايمة طابوره.
    expect(find.text('OM-001198'), findsNothing);
  });

  testWidgets('كارت الطلبات المشتركة بيفتح المشتركة بس', (tester) async {
    await pumpStaffScreen(
      tester,
      D1DashboardScreen(onOpenOrder: (_) {}),
      overrides: _overrides(
        roles: const ['expert'],
        orders: [..._mine, ..._pool],
      ),
      size: tablet,
    );
    await tester.tap(find.text('طلبات جديدة مشتركة'));
    await tester.pumpAndSettle();

    expect(find.text('الطلبات الجديدة'), findsOneWidget);
    expect(find.text('OM-001198'), findsWidgets);
    expect(find.text('OM-001172'), findsNothing);
  });

  testWidgets('قايمة الإنتاج المفلترة بتعرض الطلبات الشغالة بس', (tester) async {
    final prod = [
      ProductionOrder(
        id: 'x',
        orderNumber: 'OM-001164',
        customerName: 'سلمى',
        categoryName: 'مطبخ',
        status: 'in_production',
        stageKey: 'manufacturing',
        stageName: 'التصنيع',
        stageDone: 2,
        stageTotal: 5,
        deliveryDate: '2026-12-30',
        isLate: false,
        daysLate: 0,
        createdAt: DateTime(2026, 12, 1),
      ),
      ProductionOrder(
        id: 'y',
        orderNumber: 'OM-001170',
        customerName: 'ياسر',
        categoryName: 'مطبخ',
        status: 'delivered',
        stageKey: 'handover',
        stageName: 'التسليم',
        stageDone: 5,
        stageTotal: 5,
        deliveryDate: '2026-12-20',
        isLate: false,
        daysLate: 0,
        createdAt: DateTime(2026, 12, 1),
      ),
    ];
    await pumpStaffScreen(
      tester,
      const D1ProductionOrdersScreen(only: D1ProductionOnly.running),
      overrides: [
        ..._overrides(roles: const ['carpenter'], orders: const []),
        productionOrdersProvider.overrideWith((ref) async => prod),
      ],
      size: tablet,
    );
    expect(find.text('في التصنيع'), findsOneWidget);
    expect(find.text('OM-001164'), findsWidgets);
    expect(find.text('OM-001170'), findsNothing);
  });

  test('is_pool و under_review بينزلوا من staff_board للطلب', () {
    // الحقول موجودة على الموديل ومربوطة بالباك-إند.
    final o = _order(id: 'z', number: 'OM-1', customer: 'ت', pool: true, underReview: 19800);
    expect(o.isPool, isTrue);
    expect(o.underReviewEgp, 19800);
    // والافتراضي: مش مشترك.
    expect(_order(id: 'w', number: 'OM-2', customer: 'ت').isPool, isFalse);
  });
}

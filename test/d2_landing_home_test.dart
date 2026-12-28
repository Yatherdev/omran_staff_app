// الرئيسية من المسار الحقيقي اللي التطبيق بيفتح عليه: /home -> D2PipelineScreen.
// كل دور لازم يشوف كروته هو، والشريط الجانبي مايتغيّرش.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_board.dart';
import 'package:omran_staff/directions/d1_queue/d1_tokens.dart';
import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';
import 'package:omran_staff/directions/d2_pipeline/d2_pipeline_screen.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';

import 'support/staff_harness.dart';

EmployeeOrder _o({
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
  String message = 'مستني رد العميل',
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
      lastMessage: message,
      lastMessageAt: DateTime(2026, 12, 20, 18, 30),
      isLate: late,
      daysLate: daysLate,
      staffFirstActionAt: null,
      createdAt: DateTime(2026, 12, 10),
      isPool: pool,
      underReviewEgp: underReview,
    );

final _mine = [
  _o(id: 'a', number: 'OM-001172', customer: 'منى'),
  _o(id: 'b', number: 'OM-001174', customer: 'سامي'),
  _o(id: 'c', number: 'OM-001175', customer: 'هدى', paid: 20000),
  _o(id: 'd', number: 'OM-001185', customer: 'كريم'),
];
final _pool = [
  _o(id: 'p1', number: 'OM-001198', customer: 'إيمان', pool: true, status: 'submitted'),
  _o(id: 'p2', number: 'OM-001197', customer: 'طارق', pool: true, status: 'submitted'),
];
final _rest = [
  _o(id: 'e', number: 'OM-001166', customer: 'أحمد', late: true, daysLate: 4),
  _o(id: 'f', number: 'OM-001203', customer: 'سلمى', status: 'quoted'),
  _o(id: 'g', number: 'OM-001210', customer: 'Ahmed Yasser', status: 'in_review', underReview: 19800),
];

List<Override> _overrides(StaffSession session, List<EmployeeOrder> orders) => [
      ...sampleOverrides(session: session),
      employeeOrdersProvider.overrideWith((ref) async => orders),
      d1BoardProvider.overrideWith((ref) async {
        final rows = <D1BoardRow>[
          for (final o in orders)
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
      productionOrdersProvider.overrideWith((ref) async => [
            ProductionOrder(
              id: 'x',
              orderNumber: 'OM-001164',
              customerName: 'سلمى',
              categoryName: 'مطبخ',
              status: 'ready_for_delivery',
              stageKey: 'handover',
              stageName: 'التسليم',
              stageDone: 4,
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
          ]),
      productionStagesWithoutPhotosProvider.overrideWith((ref) async => 0),
    ];

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  const land = Size(1180, 820);

  Future<void> pump(WidgetTester tester, StaffSession session,
      List<EmployeeOrder> orders) async {
    await pumpStaffScreen(
      tester,
      D2PipelineScreen(session: session),
      overrides: _overrides(session, orders),
      size: land,
    );
  }

  testWidgets('المالك: خمس كروت أرقام على مسار الطلبات', (t) async {
    await pump(t, staffSessionOf(area: 'manager', roles: const ['owner']),
        [..._mine, ..._pool, ..._rest]);
    expect(find.text('نظرة على الورشة'), findsOneWidget);
    // «الفلوس» موجودة كمان في الشريط الجانبي.
    expect(find.text('الفلوس'), findsWidgets);
    expect(find.text('متأخر'), findsOneWidget);
    expect(find.text('مستني العميل'), findsOneWidget);
    expect(find.text('طابوري'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.text('عروض السعر'), findsWidgets);
  });

  testWidgets('الخبير: طابوره والطلبات المشتركة', (t) async {
    await pump(t, staffSessionOf(area: 'employee', roles: const ['expert']),
        [..._mine, ..._pool]);
    expect(find.text('طابوري'), findsOneWidget);
    expect(find.text('طلبات جديدة مشتركة'), findsOneWidget);
    expect(find.text('مستنية دفعة مقدمة'), findsOneWidget);
    expect(find.text('مسار الطلبات'), findsNothing);
  });

  testWidgets('النجار: أربع كروت تصنيع', (t) async {
    await pump(t, staffSessionOf(area: 'production', roles: const ['carpenter']),
        const []);
    expect(find.text('شغلي'), findsOneWidget);
    expect(find.text('في التصنيع'), findsOneWidget);
    expect(find.text('مستنية صور'), findsOneWidget);
    expect(find.text('خلصت'), findsOneWidget);
    expect(find.text('مسار الطلبات'), findsNothing);
  });

  testWidgets('الموبايل: الكارت بياخد طول محتواه مش ٣٠٠', (t) async {
    final s = staffSessionOf(area: 'production', roles: const ['carpenter']);
    await pumpStaffScreen(
      t,
      D2PipelineScreen(session: s),
      overrides: _overrides(s, const []),
      size: const Size(390, 844),
    );
    final card = t.getSize(find.byType(D1Card).first);
    expect(card.height, lessThan(300));
    expect(card.height, greaterThan(100));
  });

  testWidgets('التابلت: الكروت لسه بارتفاع واحد عشان الصف يستوي', (t) async {
    final s = staffSessionOf(area: 'production', roles: const ['carpenter']);
    await pumpStaffScreen(
      t,
      D2PipelineScreen(session: s),
      overrides: _overrides(s, const []),
      size: land,
    );
    final cards = find.byType(D1Card);
    expect(t.getSize(cards.at(0)).height, t.getSize(cards.at(1)).height);
  });

  testWidgets('الموارد: لسه على مسار الطلبات مش على لوحة الكروت', (t) async {
    await pump(t, staffSessionOf(area: 'resources', roles: const ['resources']),
        const []);
    expect(find.text('نظرة على الورشة'), findsNothing);
    expect(find.text('طابوري'), findsNothing);
    expect(find.text('شغلي'), findsNothing);
  });
}

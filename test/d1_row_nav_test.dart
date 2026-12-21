// صفوف القوايم بتفتح شاشتها — مش توست «بتفتح …».
//
// كل تست بيضغط أول كارت ويتأكد إن الشاشة الصح اتفتحت بالـid الصح.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_order_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_production_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_proof_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_proofs_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_staff_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_team_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_task_detail_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_tasks_screen.dart';

import 'support/staff_harness.dart';

Future<void> pump(WidgetTester tester, Widget screen) async {
  await pumpStaffScreen(tester, screen,
      overrides: sampleOverrides(), size: const Size(390, 844));
}

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('طلبات المدير: الكارت بيفتح تفاصيل الطلب', (tester) async {
    await pump(tester, const D1ManagerOrdersScreen());
    expect(find.byType(D1ManagerOrderDetailScreen), findsNothing);
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerOrderDetailScreen), findsOneWidget);
    final screen =
        tester.widget<D1ManagerOrderDetailScreen>(find.byType(D1ManagerOrderDetailScreen));
    expect(screen.orderId, isNotEmpty);
    expect(screen.orderId, 'r-1');
  });

  testWidgets('مهام المدير: الكارت بيفتح تفاصيل المهمة', (tester) async {
    await pump(tester, const D1ManagerTasksScreen());
    expect(find.byType(D1ManagerTaskDetailScreen), findsNothing);
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerTaskDetailScreen), findsOneWidget);
    final screen =
        tester.widget<D1ManagerTaskDetailScreen>(find.byType(D1ManagerTaskDetailScreen));
    expect(screen.taskId, 't-1');
  });

  testWidgets('إنتاج المدير: الكارت بيفتح أمر الإنتاج', (tester) async {
    await pump(tester, const D1ManagerProductionScreen());
    expect(find.byType(D1ProductionOrderScreen), findsNothing);
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ProductionOrderScreen), findsOneWidget);
    final screen =
        tester.widget<D1ProductionOrderScreen>(find.byType(D1ProductionOrderScreen));
    expect(screen.orderId, isNotEmpty);
  });

  testWidgets('إثباتات الدفع: الكارت بيفتح الإثبات', (tester) async {
    await pump(tester, const D1ManagerProofsScreen());
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerProofScreen), findsOneWidget);
    expect(
        tester.widget<D1ManagerProofScreen>(find.byType(D1ManagerProofScreen)).proofId,
        'pf-1');
  });

  testWidgets('الفريق: الكارت بيفتح ملف الموظف', (tester) async {
    await pump(tester, const D1ManagerTeamScreen());
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byType(D1ManagerStaffDetailScreen), findsOneWidget);
    expect(
        tester
            .widget<D1ManagerStaffDetailScreen>(find.byType(D1ManagerStaffDetailScreen))
            .profileId,
        's-1');
  });
}

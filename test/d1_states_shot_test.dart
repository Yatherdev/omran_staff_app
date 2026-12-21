// صور الحالات: فاضي / خطأ / ممنوع — عشان تتعرض مع باقي الاتجاه.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_states.dart';
import 'package:omran_staff/directions/d1_queue/d1_queue_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_payments_screen.dart';
import 'package:omran_staff/directions/d1_queue/manager_task_detail_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('d1_state_empty', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1QueueScreen(),
      overrides: sampleOverrides(empty: true),
      size: tabletSize,
    );
    await expectStaffGolden(tester, 'd1_state_empty', dir: 'goldens_d1');
  });

  testWidgets('d1_mobile_queue', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1QueueScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );
    await expectStaffGolden(tester, 'd1_mobile_queue', dir: 'goldens_d1');
  });

  testWidgets('d1_mobile_payments', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerPaymentsScreen(),
      overrides: sampleOverrides(),
      size: phoneSize,
    );
    await expectStaffGolden(tester, 'd1_mobile_payments', dir: 'goldens_d1');
  });

  testWidgets('d1_mobile_task', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1ManagerTaskDetailScreen(taskId: 't-1'),
      overrides: sampleOverrides(),
      size: phoneSize,
    );
    await expectStaffGolden(tester, 'd1_mobile_task', dir: 'goldens_d1');
  });

  testWidgets('d1_state_strip', (tester) async {
    await pumpStaffScreen(
      tester,
      Scaffold(
        backgroundColor: const Color(0xFFF6F2EC),
        body: Column(
          children: const [
            Expanded(child: D1Empty(title: 'مفيش شغل مستني', message: 'الطابور فاضي، كل حاجة اتعملت.')),
            Expanded(child: D1Error(message: 'مش قادرين نجيب الطلبات', onRetry: null)),
            Expanded(child: D1NoPermission(what: 'الصلاحيات')),
          ],
        ),
      ),
      overrides: sampleOverrides(),
      size: tabletSize,
    );
    await expectStaffGolden(tester, 'd1_state_strip', dir: 'goldens_d1');
  });
}

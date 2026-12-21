// اتجاه ١ — الدفعة ٣: الإنتاج (٨ شاشات).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_production_delay_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_notifications_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_offline_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_order_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_record_stage_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_remake_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_production_stages_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
    'd1_production_orders': const D1ProductionOrdersScreen(),
    'd1_production_order': const D1ProductionOrderScreen(orderId: 'r-1'),
    'd1_production_stages': const D1ProductionStagesScreen(orderId: 'r-1'),
    'd1_production_record': const D1ProductionRecordStageScreen(orderId: 'r-1'),
    'd1_production_delay': const D1ProductionDelayScreen(orderId: 'r-1'),
    'd1_production_remake': const D1ProductionRemakeScreen(orderId: 'r-1'),
    'd1_production_notifications': const D1ProductionNotificationsScreen(),
    'd1_production_offline': const D1ProductionOfflineScreen(),
  };

  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value,
          overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

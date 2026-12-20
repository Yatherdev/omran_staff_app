import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/production/production_misc_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_orders_screens.dart';
import 'package:omran_staff/presentation/staff/production/production_stages_screen.dart';
import 'package:omran_staff/presentation/staff/resources/resources_customer_view_screen.dart';
import 'package:omran_staff/presentation/staff/resources/resources_manufacturers_screens.dart';
import 'package:omran_staff/presentation/staff/resources/resources_materials_screens.dart';

import '../../test/support/staff_harness.dart';

/// Production + resources screenshots for visual review:
///   flutter test tool/visual/production_screens_visual_test.dart --update-goldens
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final screens = <String, Widget>{
    'prod_orders': const ProductionOrdersScreen(),
    'prod_stages': const ProductionStagesScreen(orderId: 'r-1'),
    'prod_notifications': const ProductionNotificationsScreen(),
    'prod_offline': const ProductionOfflineScreen(),
    'res_materials': const ResourcesMaterialsScreen(),
    'res_manufacturers': const ResourcesManufacturersScreen(),
    'res_customer_view': const ResourcesCustomerViewScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(
        tester,
        entry.value,
        overrides: sampleOverrides(session: staffSessionOf(area: 'production')),
        size: tabletSize,
      );
      await expectStaffGolden(tester, entry.key, dir: 'goldens_prod');
      expect(tester.takeException(), isNull);
    });
  }
}

// اتجاه ١ — الدفعة ٩: شاشات الموظف المتبقية (١١).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/employee_chat_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_complaints_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_conversations_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_intake_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_money_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_new_orders_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_photo_notes_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_preview_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_review_sent_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_tasks_screen.dart';
import 'package:omran_staff/directions/d1_queue/employee_verification_screen.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });
  final screens = <String, Widget>{
    'd1_e_new_orders': D1NewOrdersScreen(now: DateTime.utc(2026, 12, 21, 12)),
    'd1_e_money': const D1EmployeeMoneyScreen(),
    'd1_e_tasks': const D1EmployeeTasksScreen(),
    'd1_e_verification': const D1VerificationScreen(),
    'd1_e_conversations': const D1ConversationsScreen(),
    'd1_e_complaints': const D1ComplaintsScreen(),
    'd1_e_review_sent': const D1ReviewSentScreen(),
    'd1_e_intake': const D1IntakeScreen(orderId: 'r-1'),
    'd1_e_preview': const D1PreviewScreen(orderId: 'r-1'),
    'd1_e_chat': const D1ChatScreen(orderId: 'r-1'),
    'd1_e_photo_notes': const D1PhotoNotesScreen(orderId: 'r-1'),
  };
  for (final e in screens.entries) {
    testWidgets(e.key, (tester) async {
      await pumpStaffScreen(tester, e.value, overrides: sampleOverrides(), size: tabletSize);
      await expectStaffGolden(tester, e.key, dir: 'goldens_d1');
    });
  }
}

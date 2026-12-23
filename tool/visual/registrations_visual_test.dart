import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/directions/d1_queue/d1_registrations_screen.dart';
import 'package:omran_staff/presentation/staff/staff_registrations.dart';

import '../../test/support/staff_harness.dart';

/// شاشة المسجلين على مقاسين — ٣٩٠ و٣٢٠ — عشان التصميم يتشاف قبل أي حاجة.
///   flutter test tool/visual/registrations_visual_test.dart --update-goldens
void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  final sizes = <String, Size>{
    'registrations_390': const Size(390, 844),
    'registrations_320': const Size(320, 640),
  };

  for (final entry in sizes.entries) {
    testWidgets(entry.key, (tester) async {
      await pumpStaffScreen(
        tester,
        const D1RegistrationsScreen(),
        overrides: [
          ...sampleOverrides(),
          staffRegistrationsProvider
              .overrideWith((ref, query) async => sampleRegistrations(query)),
        ],
        size: entry.value,
      );
      await expectStaffGolden(tester, entry.key,
          dir: 'goldens_registrations');
    });
  }

  testWidgets('registrations_390_search', (tester) async {
    await pumpStaffScreen(
      tester,
      const D1RegistrationsScreen(),
      overrides: [
        ...sampleOverrides(),
        staffRegistrationsProvider
            .overrideWith((ref, query) async => sampleRegistrations(query)),
      ],
      size: const Size(390, 844),
    );
    await tester.enterText(find.byType(TextField), 'منى');
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await expectStaffGolden(tester, 'registrations_390_search',
        dir: 'goldens_registrations');
  });
}

/// بيانات الشاشة: ١٢٤ مسجل في الإجمالي، والقايمة المعروضة جزء منهم —
/// نفس الشكل اللي بيرجع من السيرفر (الأحدث تسجيلًا الأول).
StaffRegistrations sampleRegistrations(String query) {
  final all = <StaffRegisteredCustomer>[
    for (final row in _sampleRows)
      StaffRegisteredCustomer(
        id: row.$1,
        name: row.$2,
        phone: row.$3,
        createdAt: DateTime.tryParse(row.$4),
      ),
  ];
  final term = query.trim();
  final rows = term.isEmpty
      ? all
      : all
          .where((c) => c.name.contains(term) || c.phone.contains(term))
          .toList();
  return StaffRegistrations(
    total: 124,
    matched: term.isEmpty ? 124 : rows.length,
    rows: rows,
    truncated: false,
  );
}

const List<(String, String, String, String)> _sampleRows = [
  ('c-1', 'منى عبد الرحمن', '0106419430', '2026-12-21T09:40:00Z'),
  ('c-2', 'كريم سيد إبراهيم', '01122334455', '2026-12-20T18:05:00Z'),
  ('c-3', 'سلمى فؤاد', '01288776655', '2026-12-20T11:20:00Z'),
  ('c-4', 'هشام عادل محمود', '01555443322', '2026-12-19T14:10:00Z'),
  ('c-5', 'نور الدين حسن', '01011223344', '2026-12-18T10:00:00Z'),
  ('c-6', 'أميرة طارق', '01233445566', '2026-12-17T20:30:00Z'),
  ('c-7', 'مصطفى كامل', '01199887766', '2026-12-16T13:45:00Z'),
  ('c-8', 'ياسمين صلاح', '01066554433', '2026-12-15T09:15:00Z'),
];

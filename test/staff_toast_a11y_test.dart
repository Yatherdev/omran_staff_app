// التوست لازم يتقري بصوت عالي لقارئ الشاشة (liveRegion).

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/staff_toast.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('التوست بيعلن نفسه لقارئ الشاشة', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(staffApp(
      overrides: const [],
      child: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => staffToast(context, 'الطلب اتحفظ'),
              child: const Text('وريني توست'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('وريني توست'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('الطلب اتحفظ'), findsOneWidget);
    final semantics = tester.getSemantics(find.text('الطلب اتحفظ'));
    expect(
      semantics.getSemanticsData().hasFlag(SemanticsFlag.isLiveRegion),
      isTrue,
      reason: 'التوست مش متعلّم كـliveRegion',
    );
    // سيب مؤقّت الإخفاء يخلص عشان مايفضلش timer معلّق
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 400));
    handle.dispose();
  });
}

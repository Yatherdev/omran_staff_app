// اتجاه ١ — «جرّب تاني» بيعيد نفس الكتابة اللي فشلت، ومفيش طلب فاشل = زرار مقفول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/directions/d1_queue/d1_production_offline_screen.dart';
import 'package:omran_staff/directions/d1_queue/d1_retry.dart';
import 'package:omran_staff/directions/d1_queue/d1_widgets.dart';

import 'support/staff_harness.dart';

void main() {
  setUpAll(() async {
    await loadStaffFonts();
    await loadIconFont();
  });

  testWidgets('من غير محاولة فاشلة الزرار مقفول', (tester) async {
    await pumpStaffScreen(tester, const D1ProductionOfflineScreen(),
        overrides: sampleOverrides(), size: phoneSize);

    expect(find.text('مفيش حاجة تتعاد'), findsWidgets);
    final cta = tester.widget<D1NextAction>(find.byType(D1NextAction));
    expect(cta.onPressed, isNull);
  });

  testWidgets('لما فيه محاولة فاشلة، الزرار بيعيدها وبينجح', (tester) async {
    var runs = 0;
    final overrides = [
      ...sampleOverrides(),
      pendingWriteProvider.overrideWith(() => _PendingSeed(() => runs++)),
    ];
    await pumpStaffScreen(tester, const D1ProductionOfflineScreen(),
        overrides: overrides, size: phoneSize);

    expect(find.text('تسجيل دفعة مقدم'), findsOneWidget);

    await tester.tap(find.text('جرّب تاني').last);
    await tester.pumpAndSettle();

    expect(runs, 1, reason: 'النداء اتنفذ مرة واحدة');

    // سيب مؤقت التوست يخلص قبل ما التست يقفل.
    await tester.pump(const Duration(seconds: 6));
  });
}

class _PendingSeed extends PendingWriteNotifier {
  _PendingSeed(this.onRun);
  final void Function() onRun;

  @override
  PendingWrite? build() => (label: 'تسجيل دفعة مقدم', run: () async => onRun());
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/staff_progressive.dart';

/// التحميل التدريجي الصامت: القايمة بتطلب الصفحة اللي بعدها لما آخرها
/// يتمرسم، مرة واحدة لكل صفحة، ومابيطلبش لما مفيش صفحات أقدم.
void main() {
  testWidgets('بينادي مرة واحدة لما يتمرسم', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            StaffLoadMore(onVisible: () => calls++),
          ],
        ),
      ),
    ));
    await tester.pump();
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 1, reason: 'النداء مرة واحدة لكل صفحة، مش كل frame');
  });

  testWidgets('مابيناديش لما مفيش صفحات أقدم', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            StaffLoadMore(onVisible: () => calls++, enabled: false),
          ],
        ),
      ),
    ));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('StaffProgressive مابيرسمش القايمة كلها مرة واحدة', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: StaffProgressive(
            items: List.generate(30, (i) => i),
            batch: 10,
            builder: (item) => SizedBox(height: 40, child: Text('$item')),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
    // أول دفعة اترسمت، والبقية لسه ما اتحمّلتش كلها
    expect(find.text('29'), findsNothing);
  });
}

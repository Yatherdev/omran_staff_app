// رندر صفحة مدفوعات العميل: موبايل ٣٩٠ وتابلت أفقي ورأسي.
//   flutter test --update-goldens test/d1_customer_payments_render_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/directions/d1_queue/d1_customer_payments_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';

const _customerId = 'cust-1';

Map<String, dynamic> _pay(
  String id,
  String kind,
  String order,
  double amount,
  double paid,
  String state,
  String method, {
  String? paidAt,
  String? verifiedBy,
  String created = '2026-12-20T10:00:00Z',
}) => <String, dynamic>{
  'id': id,
  'kind': kind,
  'amount_egp': amount,
  'paid_egp': paid,
  'state': state,
  'method': method,
  'order_number': order,
  'customer_id': _customerId,
  'customer_name': 'أحمد سيد',
  'created_at': created,
  'paid_at': paidAt,
  'verified_by_name': verifiedBy,
};

final _payments = <Map<String, dynamic>>[
  _pay('p1', 'deposit', 'OM-1042', 19280, 19280, 'paid', 'instapay',
      paidAt: '2026-12-21T09:12:00Z', verifiedBy: 'محمود عبد الله'),
  _pay('p2', 'making', 'OM-1042', 14460, 5000, 'due', 'cash_at_workshop',
      created: '2026-12-22T11:00:00Z'),
  _pay('p3', 'delivery', 'OM-1042', 14460, 0, 'under_review', 'vodafone_cash',
      created: '2026-12-24T16:30:00Z'),
];

final _proofs = <Map<String, dynamic>>[
  {
    'id': 'pr1',
    'payment_id': 'p1',
    'state': 'approved',
    'created_at': '2026-12-21T09:10:00Z',
  },
  {
    'id': 'pr3',
    'payment_id': 'p3',
    'state': 'under_review',
    'created_at': '2026-12-24T16:29:00Z',
  },
];

Future<void> _loadFonts() async {
  for (final entry in {
    'IBMPlexSansArabic-Regular.ttf': FontWeight.w400,
    'IBMPlexSansArabic-Bold.ttf': FontWeight.w700,
  }.entries) {
    final bytes = File('assets/fonts/${entry.key}').readAsBytesSync();
    final loader = FontLoader('IBMPlexSansArabic')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
  final icons = File(
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
  }
}

Widget _app() => ProviderScope(
      overrides: [
        managerPaymentsProvider.overrideWith((ref) async => _payments),
        managerProofsProvider.overrideWith((ref) async => _proofs),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildStaffTheme(Sizes.fromDispatcher()),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const D1CustomerPaymentsScreen(
          customerId: _customerId,
          customerName: 'أحمد سيد',
        ),
      ),
    );

Future<void> _size(WidgetTester tester, double w, double h) async {
  tester.view.physicalSize = Size(w * 2, h * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('موبايل ٣٩٠', (tester) async {
    await _size(tester, 390, 844);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/cust_pay_390.png'));
  });

  testWidgets('تابلت أفقي', (tester) async {
    await _size(tester, 1024, 768);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/cust_pay_tablet_land.png'));
  });

  testWidgets('تابلت رأسي', (tester) async {
    await _size(tester, 768, 1024);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/cust_pay_tablet_port.png'));
  });
}

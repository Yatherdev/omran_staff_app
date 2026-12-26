// رندر شاشة تسعير العرض (الشكل «ب») بمقاسات التابلت والموبايل.
//
// الملف ده أداة رندر بس: بيشتغل على نفس الودجتس الحقيقية ببيانات تجريبية
// (مفيش شبكة ولا قاعدة)، وبيطلع صور في test/goldens.
//   flutter test --update-goldens test/d1_quote_pricing_render_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/directions/d1_queue/d1_quote_editor.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/staff_journey_v2.dart';
import 'package:omran_staff/presentation/staff/staff_photo_gallery.dart';

const _orderId = 'order-1';
const _quoteId = 'quote-1';

QuoteDraftData _draft() => QuoteDraftData(
      quoteId: _quoteId,
      roomName: 'المطبخ',
      versionId: 'version-1',
      status: 'draft',
      offerNumber: '',
      items: [
        QuoteDraftItem(
          title: 'مطبخ — خزائن علوية وسفلية',
          pricingMethod: 'بالمتر الطولي',
          basisLine: '١٤ متر طولي × ٢٬٤٠٠ ج.م للمتر الطولي × ٢ دور',
          qty: 14,
          unit: 'م',
          unitPrice: 2400,
          storeys: 2,
        ),
        QuoteDraftItem(
          title: 'رخام الأرضية',
          pricingMethod: 'بالمتر المسطح',
          basisLine: '٨ متر مربع × ٩٥٠ ج.م للمتر المربع',
          qty: 8,
          unit: 'م²',
          unitPrice: 950,
        ),
        QuoteDraftItem(
          title: 'تركيب وتشطيب',
          pricingMethod: 'مبلغ مباشر',
          basisLine: 'سعر مباشر',
          qty: 1,
          unitPrice: 12000,
        ),
      ],
      materials: [
        QuoteDraftMaterial(name: 'كونتر ميلامين', code: 'M-220', kind: 'هيكل'),
        QuoteDraftMaterial(name: 'رخام كرارا', code: 'R-08', kind: 'تشطيب'),
      ],
      paymentTerms: '٪٤٠ / ٪٣٠ / ٪٣٠',
      warrantyTerms: '٥ سنوات هيكل',
      executionPeriod: '٤٥ يوم من تاريخ التعاقد',
      exclusions: 'أعمال الكهرباء والسباكة',
      pricingConfidence: 'confirmed',
      depositPercent: 40,
      validUntil: '2027-01-10',
      total: 86800,
      leadDays: 45,
      warrantyMonths: 60,
      replacementDays: 14,
    );

QuoteRailData _rail() => QuoteRailData(
      orderNumber: 'OM-001184',
      status: 'draft',
      customerName: 'أحمد سيد',
      phone: '+20 100 214 7788',
      areaText: 'مدينة نصر، القاهرة',
      roomName: 'المطبخ',
      measurements: const [
        RequestFieldRow(label: 'الحوائط', valueCm: 300, source: 'measured'),
        RequestFieldRow(label: 'ارتفاع السقف', valueCm: 270, source: 'estimated'),
        RequestFieldRow(label: 'العمق', valueCm: 60, source: 'measured'),
        RequestFieldRow(label: 'الرخام', valueCm: null, source: 'unknown'),
      ],
      roomNote: 'عايز الخزائن لغاية السقف، والرخام يبان نضيف من الجناب. '
          'الباب يفتح على الشمال.',
      photos: const [
        QuoteRailPhoto(path: 'p1.jpg', caption: 'المطبخ من باب الدخول'),
        QuoteRailPhoto(path: 'p2.jpg', caption: 'الحوض والنافذة'),
        QuoteRailPhoto(path: 'p3.jpg', caption: 'ركنة البوتاجاز'),
        QuoteRailPhoto(path: 'p4.jpg', caption: 'السقف والشطاف'),
        QuoteRailPhoto(path: 'p5.jpg', caption: 'صورة المكان'),
      ],
      level: 'balanced',
      budgetBand: 'medium',
      placeReady: 'finishing',
      priorities: const ['أفضل استغلال للمساحة', 'سهل التنظيف'],
      orders: const [
        QuoteOrderRef(
          id: _orderId,
          number: 'OM-001184',
          category: 'المطبخ',
          status: 'draft',
        ),
        QuoteOrderRef(
          id: 'order-2',
          number: 'OM-001179',
          category: 'دريسنج',
          status: 'draft',
        ),
        QuoteOrderRef(
          id: 'order-3',
          number: 'OM-001172',
          category: 'وحدة تليفزيون',
          status: 'sent',
        ),
      ],
    );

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
  // أيقونات Material — من غيرها الأيقونات بتطلع مربعات فاضية في الرندر.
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
        staffSessionProvider.overrideWith(
          (ref) async => const StaffSession(
            userId: 'u1',
            fullName: 'أحمد سيد',
            email: 'staff@omran.test',
            employeeCode: 'E-01',
            roles: ['employee'],
            area: 'employee',
            permissions: {'issue_quote'},
          ),
        ),
        quoteDraftProvider.overrideWith((ref, quoteId) async => _draft()),
        quoteRailProvider.overrideWith((ref, key) async => _rail()),
        staffSignedUrlProvider.overrideWith((ref, key) async => ''),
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
        home: const EmployeeQuoteBuilderScreen(
          orderId: _orderId,
          quoteId: _quoteId,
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

  testWidgets('تابلت أفقي', (tester) async {
    await _size(tester, 1024, 768);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_tablet_land.png'),
    );
  });

  testWidgets('تابلت رأسي', (tester) async {
    await _size(tester, 768, 1024);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_tablet_port.png'),
    );
  });

  testWidgets('تابلت أفقي — العمود لتحت', (tester) async {
    await _size(tester, 1024, 768);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_tablet_rail_bottom.png'),
    );
  });

  testWidgets('تابلت أفقي — الشروط والتسعير', (tester) async {
    await _size(tester, 1024, 768);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    // عمود الشغل هو التاني في الشجرة (الأول العمود الجانبي).
    await tester.drag(
      find.byType(SingleChildScrollView).at(1),
      const Offset(0, -2050),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_tablet_terms.png'),
    );
  });

  testWidgets('موبايل — العمود مقفول', (tester) async {
    await _size(tester, 390, 844);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_phone_closed.png'),
    );
  });

  testWidgets('موبايل — العمود مفتوح', (tester) async {
    await _size(tester, 390, 844);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('بيانات الطلب'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_phone_open.png'),
    );
  });
}

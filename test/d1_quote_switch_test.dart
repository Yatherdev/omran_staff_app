// مبدّل الطلبات في شاشة التسعير: الاختيار بيغيّر الشاشة كلها في مكانها،
// من غير أي تنقّل لصفحة تانية.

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

const _firstOrder = 'order-1';
const _secondOrder = 'order-2';
const _firstQuote = 'quote-1';
const _secondQuote = 'quote-2';

/// الطلب الأول (OM-001184 · المطبخ): بند واحد ١٤ × ٢٬٤٠٠ = ٣٣,٦٠٠،
/// مقدم ٤٠٪، خامة واحدة، مقاسين، صورتين.
QuoteDraftData _firstDraft() => QuoteDraftData(
      quoteId: _firstQuote,
      roomName: 'المطبخ',
      versionId: '$_firstQuote-version',
      status: 'draft',
      offerNumber: '',
      items: [
        QuoteDraftItem(
          title: 'مطبخ — خزائن علوية وسفلية',
          pricingMethod: 'بالمتر الطولي',
          basisLine: '١٤ متر طولي × ٢٬٤٠٠ ج.م للمتر الطولي',
          qty: 14,
          unit: 'م',
          unitPrice: 2400,
          storeys: 1,
        ),
      ],
      materials: [QuoteDraftMaterial(name: 'MDF أبيض', code: 'MDF-18', kind: 'خشب')],
      paymentTerms: '٤٠٪ / ٣٠٪ / ٣٠٪',
      warrantyTerms: '٥ سنوات على الهيكل',
      executionPeriod: '٤٥ يوم من تاريخ التعاقد',
      exclusions: 'أعمال الكهرباء والسباكة',
      pricingConfidence: 'confirmed',
      depositPercent: 40,
      validUntil: '2027-01-10',
      total: 33600,
      leadDays: 45,
      warrantyMonths: 60,
      replacementDays: 14,
    );

/// الطلب التاني (OM-001179 · غرفة النوم): بندين، دورين، ٦ × ١٬٢٥٠ × ٢ =
/// ١٥٬٠٠٠ + تسريحة ٤٬٥٠٠ = ١٩,٥٠٠، مقدم ٥٠٪، خامتين، ٣ مقاسات، ٥ صور.
QuoteDraftData _secondDraft() => QuoteDraftData(
      quoteId: _secondQuote,
      roomName: 'غرفة النوم',
      versionId: '$_secondQuote-version',
      status: 'draft',
      offerNumber: '',
      items: [
        QuoteDraftItem(
          title: 'دريسنج غرفة النوم',
          pricingMethod: 'بالمتر الطولي',
          basisLine: '٦ متر طولي × ١٬٢٥٠ ج.م للمتر الطولي × دورين',
          qty: 6,
          unit: 'م',
          unitPrice: 1250,
          storeys: 2,
        ),
        QuoteDraftItem(
          title: 'تسريحة حائط',
          pricingMethod: 'بالوحدة',
          basisLine: 'واحدة × ٤,٥٠٠ ج.م للوحدة',
          qty: 1,
          unit: 'وحدة',
          unitPrice: 4500,
          storeys: 1,
        ),
      ],
      materials: [
        QuoteDraftMaterial(name: 'بوليمر بيج', code: 'PLM-BG', kind: 'خامة'),
        QuoteDraftMaterial(name: 'أكريليك شفاف', code: 'ACR-CL', kind: 'خامة'),
      ],
      paymentTerms: '٥٠٪ مقدم / ٥٠٪ قبل التسليم',
      warrantyTerms: '٣ سنوات على الهيكل',
      executionPeriod: '٣٠ يوم من تاريخ التعاقد',
      exclusions: 'النجارة الخارجية والدهانات',
      pricingConfidence: 'confirmed',
      depositPercent: 50,
      validUntil: '2026-12-30',
      total: 19500,
      leadDays: 30,
      warrantyMonths: 36,
      replacementDays: 10,
    );

QuoteRailData _rail(String orderId) {
  final second = orderId == _secondOrder;
  return QuoteRailData(
    customerName: 'أحمد سيد',
    orderNumber: second ? 'OM-001179' : 'OM-001184',
    status: 'draft',
    phone: '+201064319430',
    areaText: 'مدينة نصر، القاهرة',
    roomName: second ? 'غرفة النوم' : 'المطبخ',
    measurements: second
        ? const [
            RequestFieldRow(label: 'الحوائط', valueCm: 420, source: 'measured'),
            RequestFieldRow(label: 'الطول', valueCm: 260, source: 'estimated'),
            RequestFieldRow(label: 'الارتفاع', valueCm: 240, source: 'measured'),
          ]
        : const [
            RequestFieldRow(label: 'الحوائط', valueCm: 300, source: 'measured'),
            RequestFieldRow(label: 'الطول', valueCm: 180, source: 'estimated'),
          ],
    roomNote: second
        ? 'الدرج يفتح من اليمين، واللون بيج مطفي.'
        : 'عايز الخزائن لغاية السقف، والفرن جنب الحوض.',
    photos: second
        ? const [
            QuoteRailPhoto(path: 'p1.jpg', caption: 'الحيطة الشمال'),
            QuoteRailPhoto(path: 'p2.jpg', caption: 'الركنة'),
            QuoteRailPhoto(path: 'p3.jpg', caption: 'الشباك'),
            QuoteRailPhoto(path: 'p4.jpg', caption: 'الأرضية'),
            QuoteRailPhoto(path: 'p5.jpg', caption: 'الدرج'),
          ]
        : const [
            QuoteRailPhoto(path: 'k1.jpg', caption: 'الحوض'),
            QuoteRailPhoto(path: 'k2.jpg', caption: 'البلكونة'),
          ],
    level: 'balanced',
    budgetBand: 'medium',
    placeReady: 'finishing',
    priorities: const [],
    orders: [
      const QuoteOrderRef(
        id: _firstOrder,
        number: 'OM-001184',
        category: 'المطبخ',
        status: 'draft',
      ),
      const QuoteOrderRef(
        id: _secondOrder,
        number: 'OM-001179',
        category: 'دريسنج',
        status: 'draft',
      ),
    ],
  );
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
        quoteDraftProvider.overrideWith(
          (ref, quoteId) async =>
              quoteId == _secondQuote ? _secondDraft() : _firstDraft(),
        ),
        quoteBuilderProvider.overrideWith((ref, orderId) async {
          if (orderId == _secondOrder) {
            return QuoteBuilderData(
              requestId: _secondOrder,
              orderNumber: 'OM-001179',
              customerName: 'أحمد سيد',
              rooms: const [QuoteRoomOption(name: 'غرفة النوم')],
              quotes: const [
                QuoteSummary(
                  quoteId: _secondQuote,
                  roomName: 'غرفة النوم',
                  status: 'draft',
                  offerNumber: '',
                  total: 19500,
                  versionId: '$_secondQuote-version',
                ),
              ],
            );
          }
          return QuoteBuilderData(
            requestId: _firstOrder,
            orderNumber: 'OM-001184',
            customerName: 'أحمد سيد',
            rooms: const [QuoteRoomOption(name: 'المطبخ')],
            quotes: const [
              QuoteSummary(
                quoteId: _firstQuote,
                roomName: 'المطبخ',
                status: 'draft',
                offerNumber: '',
                total: 33600,
                versionId: '$_firstQuote-version',
              ),
            ],
          );
        }),
        quoteRailProvider.overrideWith((ref, key) async => _rail(key.orderId)),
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
          orderId: _firstOrder,
          quoteId: _firstQuote,
        ),
      ),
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
  final icons = File(
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('رندر قبل وبعد التبديل', (tester) async {
    // ارتفاع أطول من التابلت عشان كارت الصور والمقاسات يبانوا في الرندر.
    tester.view.physicalSize = const Size(2048, 2800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_switch_before.png'),
    );
    await tester.tap(find.text('OM-001179').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_switch_after.png'),
    );
  });

  testWidgets('اختيار طلب تاني بيبدّل الشاشة كلها في مكانها', (tester) async {
    tester.view.physicalSize = const Size(2048, 2800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // الطلب الأول: رقمه في الهيدر وبنده في المحرر، وملاحظته ومقاسه وصوره.
    expect(find.text('OM-001184'), findsWidgets);
    expect(find.text('مطبخ — خزائن علوية وسفلية'), findsOneWidget);
    expect(find.text('عايز الخزائن لغاية السقف، والفرن جنب الحوض.'), findsOneWidget);
    expect(find.textContaining('٣٠٠'), findsWidgets);
    expect(find.textContaining('٢ صور'), findsOneWidget);
    expect(find.textContaining('٣٣,٦٠٠'), findsWidgets);
    expect(find.text('MDF أبيض'), findsWidgets);
    // مدة التنفيذ بقت حقل رقمي واحد، والنص بيتولّد منه وقت الحفظ.
    expect(find.text('مدة التنفيذ (أيام)'), findsOneWidget);

    // اختيار الطلب التاني من القايمة.
    await tester.tap(find.text('OM-001179').first);
    await tester.pumpAndSettle();

    // نفس الشاشة، مفيش صفحة جديدة فوقها.
    expect(find.byType(EmployeeQuoteBuilderScreen), findsOneWidget);
    final screen = tester.widget<EmployeeQuoteBuilderScreen>(
      find.byType(EmployeeQuoteBuilderScreen),
    );
    expect(screen.orderId, _firstOrder);

    // الهيدر والمحرر بقوا للطلب التاني.
    expect(find.text('OM-001179'), findsWidgets);
    expect(find.text('دريسنج غرفة النوم'), findsOneWidget);
    expect(find.text('تسريحة حائط'), findsOneWidget);
    expect(find.text('مطبخ — خزائن علوية وسفلية'), findsNothing);

    // وكل اللي في العمود الجانبي اتبدّل معاه: الملاحظة والمقاسات والصور.
    expect(find.text('الدرج يفتح من اليمين، واللون بيج مطفي.'), findsOneWidget);
    expect(find.text('عايز الخزائن لغاية السقف، والفرن جنب الحوض.'), findsNothing);
    expect(find.textContaining('٣٠٠'), findsNothing);
    expect(find.textContaining('٤٢٠'), findsWidgets);
    expect(find.textContaining('٢ صور'), findsNothing);
    expect(find.textContaining('٥ صور'), findsOneWidget);

    // والفلوس والخامات والشروط.
    expect(find.textContaining('٣٣,٦٠٠'), findsNothing);
    expect(find.textContaining('١٩,٥٠٠'), findsWidgets);
    expect(find.text('MDF أبيض'), findsNothing);
    expect(find.text('بوليمر بيج'), findsWidgets);
    // نص الدفعات القديم مش مدخل بقى — الدفعات بتتحسب من نسبة المقدم.
    expect(find.text('٥٠٪ مقدم / ٥٠٪ قبل التسليم'), findsNothing);
    expect(find.textContaining('المقدم المطلوب'), findsOneWidget);

    // والرجوع لسه بيقفل الشاشة من أول مرة — مفيش تاريخ تنقّل اتكوّم.
    expect(tester.takeException(), isNull);
  });
  testWidgets('حقول الأرقام بفواصل آلاف، والكتابة بتتقري بالشكل الموحّد',
      (tester) async {
    tester.view.physicalSize = const Size(2048, 2800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // الطلب الأول: السعر في الحقل بفواصل زي البادج.
    expect(find.text('٢,٤٠٠'), findsWidgets);
    expect(find.text('١٤'), findsWidgets);

    // الطلب التاني: ١٢٥٠ و٤٥٠٠ في الحقول بفواصل، والإجمالي ١٩,٥٠٠.
    await tester.tap(find.text('OM-001179').first);
    await tester.pumpAndSettle();
    expect(find.text('١,٢٥٠'), findsWidgets);
    expect(find.text('٤,٥٠٠'), findsWidgets);
    expect(find.textContaining('١٩,٥٠٠'), findsWidgets);

    // كتابة 1250 في حقل السعر: بتتعرض ١,٢٥٠ والحساب زي ما هو.
    final priceField = find.ancestor(
      of: find.text('١,٢٥٠'),
      matching: find.byType(TextField),
    );
    await tester.enterText(priceField.first, '1250');
    await tester.pump();
    expect(find.text('١,٢٥٠'), findsWidgets);
    expect(find.textContaining('١٩,٥٠٠'), findsWidgets);

    // وكتابة الرقم بفواصل أصلًا بتطلع بنفس الشكل، مش ١,٢,٥٠.
    await tester.enterText(priceField.first, '1,250');
    await tester.pump();
    expect(find.text('١,٢٥٠'), findsWidgets);

    // والكمية برضه: ٦ فضلت ٦، والإجمالي مااتغيّرش.
    final qtyField = find.ancestor(
      of: find.text('٦'),
      matching: find.byType(TextField),
    );
    await tester.enterText(qtyField.first, '6');
    await tester.pump();
    expect(find.text('٦'), findsWidgets);
    expect(find.textContaining('١٩,٥٠٠'), findsWidgets);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quote_numbers.png'),
    );
  });
}

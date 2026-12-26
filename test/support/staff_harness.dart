import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/app_clock.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/directions/d1_queue/manager_permissions_screen.dart';
import 'package:omran_staff/data/auth_repository.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/employee/employee_review_replies_screen.dart';
import 'package:omran_staff/presentation/staff/manager/manager_followup_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_more_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_repository.dart';
import 'package:omran_staff/presentation/staff/production/production_repository.dart';
import 'package:omran_staff/presentation/staff/resources/resources_repository.dart';
import 'package:omran_staff/presentation/staff/staff_journey_v2.dart';
import 'package:omran_staff/presentation/staff/staff_photo_gallery.dart';

/// بتخلي دوال المنصة اللي الشاشات بتناديها (مسار الملفات المؤقتة) ترجع
/// مسار وهمي بدل ما ترمي MissingPluginException في الفحص.
void mockStaffPlatformChannels() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => '/tmp',
  );
}

/// Boots the Arabic font so goldens show real text instead of boxes.
Future<void> loadStaffFonts() async {
  mockStaffPlatformChannels();
  final loader = FontLoader('IBMPlexSansArabic');
  loader.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'));
  loader.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
  await loader.load();
}

/// Loads the Material icon font from the local Flutter SDK so the visual
/// review shows real icons instead of empty squares. Skipped silently when
/// the SDK is not where we expect it — it only affects screenshots.
Future<void> loadIconFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final candidates = [
    if (root != null) '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '${Platform.environment['HOME'] ?? ''}/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final bytes = ByteData.sublistView(await file.readAsBytes());
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(bytes));
    await loader.load();
    return;
  }
}

const Size phoneSize = Size(412, 915);
const Size tabletSize = Size(1024, 768);

StaffSession staffSessionOf({
  String area = 'manager',
  List<String>? roles,
  Set<String> permissions = const {
    'view_margin',
    'view_financials',
    'manage_staff',
    'view_all_customers',
    'issue_quote',
    'issue_contract',
    'confirm_booking',
    'reschedule_booking',
    'cancel_booking',
    'complete_booking',
    'record_payment',
    'close_order',
    'publish_stage_photos',
    'view_all_orders',
    'view_own_queue',
    'review_order',
    'handle_complaints',
    'manage_production',
    'manage_catalog',
    'manage_manufacturers',
    'manage_permissions',
  },
}) =>
    StaffSession(
      userId: 'u-1',
      fullName: 'أحمد ياسر',
      email: 'ahmed@omran.test',
      employeeCode: 'OM-1',
      roles: roles ??
          const [
            'owner',
            'management',
            'expert',
            'carpenter',
            'resources',
          ],
      area: area,
      phone: '01000000000',
      permissions: permissions,
    );

/// Sizes the surface, loads the theme and renders [child] the way the app does
/// (Arabic locale, forced RTL), with every data provider overridden.
Widget staffApp({
  required Widget child,
  required List<Override> overrides,
  Size size = phoneSize,
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildStaffTheme(
        Sizes(width: size.width, height: size.height, scale: 1, textScale: 1),
      ),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.noScaling),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      ),
    ),
  );
}

/// Sets the test surface and renders [screen]; call inside testWidgets.
Future<void> pumpStaffScreen(
  WidgetTester tester,
  Widget screen, {
  List<Override> overrides = const [],
  Size size = phoneSize,
}) async {
  // الوقت مثبّت: الشاشات اللي بتعرض «النهارده» أو عدد أيام بتقرا من appNow،
  // فالصور المرجعية ثابتة كل يوم. اللي محتاج تاريخ تاني يمرّره بنفسه.
  final saved = appNow;
  appNow = () => DateTime.utc(2026, 12, 21, 12);
  addTearDown(() => appNow = saved);
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(staffApp(
    child: screen,
    overrides: overrides,
    size: size,
  ));
  // Providers بتحل بعد أول frame، والشاشات اللي بتقرا أكتر من provider
  // محتاجة frame زيادة. من غير كده الصورة بتطلع فاضية أو ناقصة.
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Renders [screen] to `test/goldens/<name>.png` when running with
/// `--update-goldens`.
Future<void> expectStaffGolden(
  WidgetTester tester,
  String name, {
  String dir = 'goldens',
}) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('$dir/$name.png'),
  );
}

// ---------------------------------------------------------------------------
// Sample data
// ---------------------------------------------------------------------------

EmployeeOrder sampleOrder({
  String id = 'r-1',
  String number = 'OM-001149',
  String customer = 'منى عبد الرحمن',
  String category = 'أثاث',
  String status = 'quoted',
  double total = 84000,
  double paid = 33600,
  bool late = false,
  int daysLate = 0,
  String lastMessage = 'مستنية العرض النهائي',
  bool untouched = false,
}) =>
    EmployeeOrder(
      id: id,
      orderNumber: number,
      customerName: customer,
      categoryName: category,
      areaText: 'شقة ١٢٠ م',
      sizeText: 'صالة ٥×٤',
      total: total,
      paid: paid,
      status: status,
      stageLabel: 'في الورشة',
      lastMessage: lastMessage,
      lastMessageAt: DateTime(2026, 12, 20, 18, 30),
      isLate: late,
      daysLate: daysLate,
      staffFirstActionAt: untouched ? null : DateTime(2026, 12, 18, 10),
      createdAt: DateTime(2026, 12, 17, 9, 15),
    );

List<EmployeeOrder> sampleOrders() => [
      sampleOrder(),
      sampleOrder(
        id: 'r-2',
        number: 'OM-001150',
        customer: 'كريم سيد',
        category: 'مطبخ',
        status: 'in_production',
        total: 156000,
        paid: 62400,
        late: true,
        daysLate: 3,
        lastMessage: 'عايز أعرف مرحلة التصنيع',
      ),
      sampleOrder(
        id: 'r-3',
        number: 'OM-001151',
        customer: 'سلمى فؤاد',
        category: 'أثاث',
        status: 'awaiting_customer',
        total: 22000,
        paid: 0,
        lastMessage: 'محتاجة تعديل في المقاسات',
      ),
      sampleOrder(
        id: 'r-4',
        number: 'OM-001152',
        customer: 'هشام عادل',
        category: 'غرف نوم',
        status: 'contracted',
        total: 240000,
        paid: 96000,
        lastMessage: 'العقد اتوافق عليه',
      ),
      sampleOrder(
        id: 'r-5',
        number: 'OM-001153',
        customer: 'نور الدين حسن',
        category: 'مكتب',
        status: 'new',
        total: 0,
        paid: 0,
        lastMessage: 'بعت المقاسات ومستني رد',
        untouched: true,
      ),
    ];

Map<String, dynamic> sampleDashboard() => {
      'monthRevenue': 512000,
      'monthCollected': 296000,
      'openCount': 7,
      'recent': [
        {
          'id': 'r-1',
          'order_number': 'OM-001149',
          'customer_name': 'منى عبد الرحمن',
          'status': 'quoted',
          'total_egp': 84000,
        },
        {
          'id': 'r-2',
          'order_number': 'OM-001150',
          'customer_name': 'كريم سيد',
          'status': 'in_production',
          'total_egp': 156000,
        },
        {
          'id': 'r-3',
          'order_number': 'OM-001151',
          'customer_name': 'سلمى فؤاد',
          'status': 'awaiting_customer',
          'total_egp': 22000,
        },
      ],
    };

List<Map<String, dynamic>> sampleTasks() => [
      {
        'id': 't-1',
        'title': 'دفعة مستنية تأكيد',
        'type': 'payment_due',
        'request_id': 'r-1',
        'priority': 'high',
        'order_number': 'OM-001149',
        'due_at': '2026-12-19T12:00:00Z',
        'status': 'open',
      },
      {
        'id': 't-2',
        'title': 'عقد مستني إصدار',
        'type': 'contract_issue',
        'request_id': 'r-2',
        'priority': 'normal',
        'order_number': 'OM-001152',
        'due_at': '2026-12-22T12:00:00Z',
        'status': 'open',
      },
      {
        'id': 't-3',
        'title': 'شكوى مفتوحة بقالها ٣ أيام',
        'request_id': 'r-3',
        'priority': 'normal',
        'type': 'complaint_opened',
        'order_number': 'OM-001150',
        'due_at': null,
        'status': 'open',
      },
    ];

List<Map<String, dynamic>> samplePayments() => [
      {
        'id': 'p-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'amount_egp': 33600,
        'state': 'paid',
        'kind': 'deposit',
        'method': 'instapay',
        'paid_at': '2026-12-18T10:00:00Z',
      },
      {
        'id': 'p-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'amount_egp': 62400,
        'state': 'paid',
        'kind': 'deposit',
        'method': 'cash',
        'paid_at': '2026-12-15T10:00:00Z',
      },
      {
        'id': 'p-3',
        'order_number': 'OM-001152',
        'customer_name': 'هشام عادل',
        'amount_egp': 96000,
        'state': 'under_review',
        'kind': 'deposit',
        'method': 'bank',
        'paid_at': null,
      },
      // مستحقة لسه — عشان عدّاد «مستحق» يبان ومجموع العدادات يفضل = مجموع الصفوف.
      {
        'id': 'p-4',
        'order_number': 'OM-001151',
        'customer_name': 'سلمى فؤاد',
        'amount_egp': 48000,
        'state': 'due',
        'kind': 'final',
        'method': 'instapay',
        'paid_at': null,
      },
    ];

List<Map<String, dynamic>> sampleProofs() => [
      {
        'id': 'pf-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'state': 'under_review',
        'reference': 'INSTA-88231',
        'storage_path': 'proofs/a.jpg',
        'payment': {'amount_egp': 33600, 'method': 'instapay', 'kind': 'deposit'},
      },
      {
        'id': 'pf-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'state': 'approved',
        'reference': 'CASH-1180',
        'storage_path': 'proofs/b.jpg',
        'payment': {'amount_egp': 62400, 'method': 'cash', 'kind': 'deposit'},
      },
    ];

List<Map<String, dynamic>> sampleQuotes() => [
      {
        'id': 'q-1',
        'request_id': 'r-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'status': 'sent',
        'version_id': 'v-1',
        'total': 84000,
        'margin_egp': 18400,
        'margin_percent': 21.9,
        // الشكل الحقيقي لـmanagerQuotesProvider.
        'current_version_id': 'v-1',
        'version': {
          'id': 'v-1',
          'quote_id': 'q-1',
          'status': 'sent',
          'total': 84000,
          'version_no': 1,
        },
      },
      {
        'id': 'q-2',
        'request_id': 'r-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'status': 'accepted',
        'version_id': 'v-2',
        'total': 156000,
        'margin_egp': 31200,
        'margin_percent': 20.0,
        'current_version_id': 'v-2',
        'version': {
          'id': 'v-2',
          'quote_id': 'q-2',
          'status': 'accepted',
          'total': 156000,
          'version_no': 2,
        },
      },
    ];

List<Map<String, dynamic>> sampleDeliveries() => [
      {
        'id': 'd-1',
        'request_id': 'r-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'delivered_at': '2026-12-16T10:00:00Z',
        'warranty_months': 12,
        'warranty_end': '2027-12-16',
        'outstanding_amount_egp': 50400,
        'review_requested_at': '2026-12-16T10:05:00Z',
        'decision': null,
        'request_status': 'delivered',
      },
      {
        'id': 'd-3',
        'request_id': 'r-9',
        'order_number': 'OM-001140',
        'customer_name': 'هشام عادل',
        'delivered_at': '2026-12-05T10:00:00Z',
        'outstanding_amount_egp': 0,
        'warranty_end': '2027-12-05',
        'review_requested_at': null,
        'decision': 'approved',
        'request_status': 'closed',
      },
      {
        'id': 'd-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'delivered_at': '2026-12-10T10:00:00Z',
        'outstanding_amount_egp': 0,
        'warranty_end': '2027-12-10',
        'review_requested_at': null,
        'decision': null,
        'request_status': 'delivered',
      },
    ];

List<Map<String, dynamic>> sampleBookings() => [
      {
        'id': 'b-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'kind': 'measurement',
        'scheduled_at': '2026-12-21T11:00:00Z',
        'status': 'requested',
        'address': 'المعادي، القاهرة',
      },
      {
        'id': 'b-3',
        'order_number': 'OM-001151',
        'customer_name': 'هشام عادل',
        'kind': 'workshop_visit',
        'scheduled_at': '2026-12-18T10:00:00Z',
        'status': 'cancelled',
        'address': 'مدينة نصر، القاهرة',
      },
      {
        'id': 'b-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'kind': 'delivery',
        'scheduled_at': '2026-12-23T15:00:00Z',
        'status': 'confirmed',
        'address': 'مدينة نصر، القاهرة',
      },
    ];

/// حجز معاينة بالأعمدة اللي ميجريشن المعاينة بيكتبها
/// (address_ar / note / outcome_note / requested_by) + حالة الطلب معاه.
List<Map<String, dynamic>> sampleInspectionBookings() => [
      {
        'id': 'b-ins-1',
        'request_id': 'r-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'kind': 'inspection',
        'scheduled_at': '2026-12-23T10:00:00Z',
        'status': 'requested',
        'address_ar': '٥ شارع النصر، المعادي، الدور التالت',
        'note': 'الجرس مش شغال، كلمني قبل ما تطلع',
        'staff_note': null,
        'outcome_note': null,
        'requested_by': 'customer',
        'needs_inspection': true,
        'inspection_note': 'محتاجين نقيس الصالة والمطبخ قبل التسعير',
        'request_status': 'verification_requested',
      },
      {
        'id': 'b-ins-2',
        'request_id': 'r-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'kind': 'inspection',
        'scheduled_at': '2026-12-18T09:00:00Z',
        'status': 'done',
        'address_ar': 'مدينة نصر، القاهرة',
        'note': null,
        'staff_note': 'الفني راح معاه مسطرة ليزر',
        'outcome_note': 'الصالة ٥×٤، المطبخ ٣×٢٫٥ — مفيش عوائق',
        'requested_by': 'customer',
        'needs_inspection': false,
        'inspection_note': null,
        'request_status': 'in_review',
      },
    ];

/// حجوزات الورشة: الجاي (مؤكد · فات · اتغيّر) واللي تم — بنفس أعمدة
/// `managerBookingsProvider` بعد إضافة confirmed_by/completed_by.
List<Map<String, dynamic>> sampleWorkshopBookings() => [
      {
        'id': 'b-w-1',
        'request_id': 'r-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'phone': '01000000001',
        'kind': 'inspection',
        'scheduled_at': '2026-12-22T10:00:00Z',
        'status': 'confirmed',
        'address_ar': '٥ شارع النصر، المعادي، الدور التالت',
        'confirmed_by_name': 'أحمد الخبير',
        'rescheduled_at': null,
        'completed_at': null,
        'completed_by_name': null,
        'outcome_note': null,
        'lat': 30.05,
        'lng': 31.25,
      },
      {
        'id': 'b-w-2',
        'request_id': 'r-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'phone': '01000000002',
        'kind': 'inspection',
        'scheduled_at': '2026-12-19T09:00:00Z',
        'status': 'confirmed',
        'address_ar': 'مدينة نصر، القاهرة',
        'confirmed_by_name': 'أحمد الخبير',
        'rescheduled_at': null,
        'completed_at': null,
        'completed_by_name': null,
        'outcome_note': null,
      },
      {
        'id': 'b-w-3',
        'request_id': 'r-3',
        'order_number': 'OM-001151',
        'customer_name': 'هدى فتحي',
        'phone': '01000000003',
        'kind': 'inspection',
        'scheduled_at': '2026-12-23T11:00:00Z',
        'status': 'requested',
        'address_ar': 'المنصورة، الدقهلية',
        'confirmed_by_name': null,
        'rescheduled_at': '2026-12-20T18:00:00Z',
        'completed_at': null,
        'completed_by_name': null,
        'outcome_note': null,
      },
      {
        'id': 'b-w-6',
        'request_id': 'r-6',
        'order_number': 'OM-001154',
        'customer_name': 'إيمان صلاح',
        'phone': '01000000006',
        'kind': 'inspection',
        'scheduled_at': '2026-12-21T16:00:00Z',
        'status': 'confirmed',
        'address_ar': 'سمنود، الغربية',
        'confirmed_by_name': 'أحمد الخبير',
        'rescheduled_at': null,
        'completed_at': null,
        'completed_by_name': null,
        'outcome_note': null,
      },
      {
        'id': 'b-w-4',
        'request_id': 'r-4',
        'order_number': 'OM-001152',
        'customer_name': 'سامي عبد الله',
        'phone': '01000000004',
        'kind': 'inspection',
        'scheduled_at': '2026-12-21T10:30:00Z',
        'status': 'done',
        'address_ar': 'طلخا، الدقهلية',
        'completed_at': '2026-12-21T10:30:00Z',
        'completed_by_name': 'محمود الفني',
        'outcome_note': 'الصالة ٥×٤، المطبخ ٣×٢٫٥ — مفيش عوائق',
        'lat': 31.05,
        'lng': 31.38,
      },
      {
        'id': 'b-w-5',
        'request_id': 'r-5',
        'order_number': 'OM-001153',
        'customer_name': 'نادية شريف',
        'phone': '01000000005',
        'kind': 'inspection',
        'scheduled_at': '2026-12-15T09:00:00Z',
        'status': 'done',
        'address_ar': 'المعادي، القاهرة',
        'completed_at': '2026-12-15T09:00:00Z',
        'completed_by_name': 'محمود الفني',
        'outcome_note': 'محتاجة عينة خشب قبل التسعير',
      },
    ];

/// نفس تفاصيل الطلب، بس الطلب مستني معاينة والزيارة معاينة.
Map<String, dynamic> sampleManagerOrderInspection() {
  final m = Map<String, dynamic>.from(sampleManagerOrder());
  m['order'] = {
    ...(m['order'] as Map),
    'status': 'verification_requested',
    'needs_inspection': true,
    'inspection_note': 'محتاجين نقيس الصالة والمطبخ قبل التسعير',
  };
  m['booking'] = {
    'id': 'b-ins-1',
    'kind': 'inspection',
    'scheduled_at': '2026-12-23T10:00:00Z',
    'status': 'confirmed',
    'address_ar': '٥ شارع النصر، المعادي، الدور التالت',
    'note': 'الجرس مش شغال، كلمني قبل ما تطلع',
    'outcome_note': null,
  };
  return m;
}

List<Map<String, dynamic>> sampleConversations() => [
      // نفس أعمدة provider المحادثات: conversations(id, request_id,
      // customer_id, status, updated_at) + order_number + customer_name.
      {
        'id': 'c-1',
        'request_id': 'r-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'status': 'open',
        'updated_at': '2026-12-20T18:30:00Z',
      },
      {
        'id': 'c-2',
        'request_id': 'r-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'status': 'closed',
        'updated_at': '2026-12-20T16:10:00Z',
      },
    ];

// نفس الأعمدة اللي employeeComplaintsProvider بيسحبها بالظبط.
List<Map<String, dynamic>> sampleComplaints() => [
      {
        'id': 'cp-1',
        'kind': 'quality',
        'order_number': 'OM-001150',
        'description': 'خدش في الدولاب من ناحية الباب اليمين، واتلاحظ يوم التسليم.',
        'photo_paths': ['a.jpg'],
        'status': 'open',
        'created_at': '2026-12-17T09:00:00Z',
        'staff_note': null,
      },
    ];

// نفس أعمدة notifications: (id, type, payload, read_at, created_at) —
// العنوان والنص جوّه payload، مفيش أعمدة title/body.
List<Map<String, dynamic>> sampleNotifications() => [
      {
        'id': 1,
        'type': 'payment_paid',
        'payload': {
          'title_ar': 'اتأكدت دفعتك',
          'body_ar': 'شكرًا، اتأكدت الدفعة والطلب ماشي.',
          'request_id': 'r-1',
        },
        'read_at': null,
        'created_at': '2026-12-20T10:15:00Z',
      },
      {
        'id': 2,
        'type': 'request_ready_for_delivery',
        'payload': {
          'title_ar': 'طلبك جاهز للتسليم',
          'body_ar': 'تقدر تحجز موعد استلام من صفحة الطلب.',
        },
        'read_at': null,
        'created_at': '2026-12-19T09:00:00Z',
      },
    ];

List<Map<String, dynamic>> sampleSlots() => [
      for (var i = 0; i < 7; i++)
        {
          'day': '2026-12-${21 + i}',
          'capacity': 4,
          'booked': i.isEven ? 3 : 0,
          'free': i.isEven ? 1 : 4,
        },
    ];

List<VerificationItem> sampleVerifications() => [
      VerificationItem(
        id: 'v-1',
        status: 'pending',
        createdAt: DateTime.utc(2026, 12, 20, 10),
        orderNumber: 'OM-001149',
        requestId: 'r-1',
        requestedBy: 'منى عبد الرحمن',
        versionNo: 2,
        total: 84000,
      ),
      VerificationItem(
        id: 'v-2',
        status: 'approved',
        createdAt: DateTime.utc(2026, 12, 18, 9),
        orderNumber: 'OM-001150',
        requestId: 'r-2',
        requestedBy: 'كريم سيد',
        versionNo: 1,
        total: 56000,
      ),
    ];

List<Map<String, dynamic>> sampleCustomers() => [
      {
        'id': 'cu-1',
        'full_name': 'منى عبد الرحمن',
        'phone': '01000000001',
        'email': 'mona@test.dev',
        'created_at': '2026-11-02T10:00:00Z',
        'orders': 3,
      },
      {
        'id': 'cu-2',
        'full_name': 'كريم سيد',
        'phone': '01000000002',
        'email': 'karim@test.dev',
        'created_at': '2026-12-01T10:00:00Z',
        'orders': 1,
      },
    ];

List<Map<String, dynamic>> sampleStaff() => [
      {
        'id': 's-1',
        'profile_id': 's-1',
        'name': 'أحمد ياسر',
        'username': 'ahmed',
        'roles': ['owner', 'management'],
        'is_active': true,
        'created_at': '2026-11-01T10:00:00Z',
      },
      {
        'id': 's-2',
        'profile_id': 's-2',
        'name': 'محمود النجار',
        'username': 'mahmoud',
        'roles': ['expert'],
        'is_active': true,
        'created_at': '2026-11-05T10:00:00Z',
      },
      {
        'id': 's-3',
        'profile_id': 's-3',
        'name': 'سيد الورشة',
        'username': 'sayed',
        'roles': ['carpenter'],
        'is_active': false,
        'created_at': '2026-11-08T10:00:00Z',
      },
    ];

List<Map<String, dynamic>> sampleAudit() => [
      {
        'id': 'a-1',
        'actor_name': 'محمود النجار',
        'action': 'staff_record_delivery',
        'entity': 'quote_versions',
        'entity_id': 'v-1',
        'table_name': 'requests',
        'created_at': '2026-12-20T12:00:00Z',
      },
    ];

List<Map<String, dynamic>> sampleProduction() => [
      {
        'id': 'po-1',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'stage': 'manufacturing',
        'stage_label': 'تصنيع',
        'scheduled_at': '2026-12-22T10:00:00Z',
        'late': true,
      },
    ];

List<Map<String, dynamic>> sampleWarranties() => [
      {
        'request_id': 'r-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'title': 'دولاب ٣ ضلفة',
        'warranty_months': 24,
        'warranty_end': '2028-12-16',
        'source': 'delivery',
      },
      {
        'request_id': 'r-2',
        'order_number': 'OM-001150',
        'customer_name': 'كريم سيد',
        'title': 'الطلب كله',
        'warranty_months': 12,
        'warranty_end': '2027-12-10',
        'source': 'delivery',
      },
    ];

List<Map<String, dynamic>> sampleRefunds() => [
      {
        'id': 'rf-1',
        'order_number': 'OM-001149',
        'customer_name': 'منى عبد الرحمن',
        'amount_egp': 5000,
        'reason': 'تأخير في التسليم',
        'created_at': '2026-12-19T10:00:00Z',
      },
    ];


/// صفوف شاشة الطلبات (board) — نفس شكل اللي الجدول بيرسمه.
List<EmployeeOrderRow> sampleBoardRows() => [
      for (var i = 0; i < 6; i++)
        EmployeeOrderRow(
          id: 'r-${i + 1}',
          orderNumber: 'OM-00114${9 + i}',
          customerName: ['منى عبد الرحمن', 'كريم سيد', 'سلمى فؤاد', 'هشام عادل'][i % 4],
          categoryName: ['أثاث', 'مطبخ', 'غرف نوم'][i % 3],
          areaText: 'شقة ١٢٠ م',
          status: ['quoted', 'in_production', 'awaiting_customer', 'contracted', 'submitted', 'delivered'][i],
          budgetBand: '١٥٠–٢٥٠ ألف',
          total: 84000 + i * 20000,
          paid: 33600,
          isLate: i == 1,
          daysLate: i == 1 ? 3 : 0,
          untouched: i == 4,
          submittedAt: DateTime(2026, 12, 17 + i, 9),
          lastMoveStatus: null,
          lastMoveAt: null,
          openTaskTitle: i == 0 ? 'دفعة مستنية تأكيد' : null,
          bookingKind: null,
          bookingAt: null,
          deliveryDate: null,
          handoverOn: null,
        ),
    ];


/// أوامر التصنيع.
List<ProductionOrder> sampleProductionOrders() => [
      // طلب متعاقد عليه ولسه ما بدأش: لسه مفيش مرحلة مسجلة.
      ProductionOrder(
        id: 'po-0',
        orderNumber: 'OM-001149',
        customerName: 'منى عبد الرحمن',
        categoryName: 'صالون',
        status: 'contracted',
        stageKey: '',
        stageName: 'مستني البدء',
        stageDone: 0,
        stageTotal: 3,
        deliveryDate: '2027-01-15T10:00:00Z',
        isLate: false,
        daysLate: 0,
        createdAt: DateTime(2026, 12, 10),
      ),
      for (var i = 0; i < 4; i++)
        ProductionOrder(
          id: 'po-${i + 1}',
          orderNumber: 'OM-00115$i',
          customerName: ['كريم سيد', 'منى عبد الرحمن', 'هشام عادل'][i % 3],
          categoryName: ['مطبخ', 'أثاث', 'غرف نوم'][i % 3],
          status: 'in_production',
          stageKey: ['manufacturing', 'finishing', 'handover', 'handover'][i],
          stageName: ['قيد التصنيع', 'التشطيب', 'التسليم', 'التسليم'][i],
          stageDone: i + 1,
          stageTotal: 3,
          deliveryDate: '2026-12-2${i}T10:00:00Z',
          isLate: i == 1,
          daysLate: i == 1 ? 2 : 0,
          createdAt: DateTime(2026, 12, 10 + i),
        ),
    ];

/// كتالوج الموارد: مصنّعين وخامات بألوان وأسعار.
Map<String, dynamic> sampleCatalog() => {
      'manufacturers': [
        {'id': 'mf-1', 'name': 'مصنع النيل', 'kind': 'MDF', 'is_active': true},
        {'id': 'mf-2', 'name': 'الشرق للخشب', 'kind': 'كونتر', 'is_active': true},
        {'id': 'mf-3', 'name': 'مصنع قديم', 'kind': 'MDF', 'is_active': false},
      ],
      'materials': [
        {
          'id': 'm-1',
          'code': 'WD-101',
          'name_ar': 'كونتر أبيض',
          'color': 'أبيض',
          'hex': 'FFF7F3EC',
          'manufacturer_id': 'mf-1',
          'manufacturer_name': 'مصنع النيل',
          'manufacturer_kind': 'MDF',
          'orders': 12,
          'board_price': 1450,
          'price_unit': 'لوح',
          'has_price': true,
          'is_active': true,
          'cost': {'purchase_price': 1200, 'unit': 'لوح'},
        },
        {
          'id': 'm-2',
          'code': 'WD-102',
          'name_ar': 'كونتر بيج',
          'color': 'بيج',
          'hex': 'FFE8DCCB',
          'manufacturer_id': 'mf-2',
          'manufacturer_name': 'الشرق للخشب',
          'manufacturer_kind': 'كونتر',
          'orders': 7,
          'board_price': 1620,
          'price_unit': 'لوح',
          'has_price': true,
          'is_active': true,
          'cost': {'purchase_price': 1350, 'unit': 'لوح'},
        },
        {
          'id': 'm-3',
          'code': 'WD-103',
          'name_ar': 'كونتر بني',
          'color': 'بني',
          'hex': 'FF8A5B38',
          'manufacturer_id': 'mf-1',
          'manufacturer_name': 'مصنع النيل',
          'manufacturer_kind': 'MDF',
          'orders': 3,
          'board_price': null,
          'price_unit': null,
          'has_price': false,
          'is_active': true,
          'cost': null,
        },
      ],
    };


/// تفاصيل الطلب — الشاشة الأهم للموظف.
EmployeeOrderDetail sampleOrderDetail(
    {bool empty = false, EmployeeOrder? orderOverride}) {
  final order = orderOverride ?? sampleOrder();
  if (empty) {
    return EmployeeOrderDetail(
      order: order,
      customerId: 'c-1',
      phone: '',
      widthCm: null,
      depthCm: null,
      heightCm: null,
      notes: '',
      contractSigned: false,
      contractDate: '',
      warrantyMonths: null,
      stageSteps: const [],
    );
  }
  return EmployeeOrderDetail(
    order: order,
    customerId: 'c-1',
    phone: '01000000001',
    widthCm: 240,
    depthCm: 60,
    heightCm: 220,
    notes: 'لازم يتفكك قبل الدخول، والشقة في الدور التالت.',
    contractSigned: true,
    contractDate: '2026-12-19',
    warrantyMonths: 24,
    level: 'premium',
    placeReady: 'ready',
    budgetBand: 'medium',
    needs: const ['مساحة تخزين', 'مرآة', 'إضاءة'],
    priorities: const ['السعر', 'الجودة'],
    fieldGroups: const [
      RequestFieldGroup(title: 'الصالة', rows: [
        RequestFieldRow(label: 'العرض', valueCm: 240, source: 'measured'),
        RequestFieldRow(label: 'العمق', valueCm: 60, source: 'estimated'),
      ]),
    ],
    photos: const [
      OrderPhoto(id: 'p1', path: 'a.jpg', kind: 'place'),
      OrderPhoto(id: 'p2', path: 'b.jpg', kind: 'reference'),
    ],
    materials: const [
      OrderMaterial(code: 'WD-101', nameAr: 'كونتر أبيض', manufacturerAr: 'مصنع النيل'),
    ],
    stageSteps: const [
      ('تم الاستلام', 'done'),
      ('مراجعة فنية', 'current'),
      ('عرض سعر', 'todo'),
      ('تعاقد', 'todo'),
    ],
  );
}

/// وحدات الطلب.
OrderUnitsData sampleOrderUnits({bool empty = false}) => empty
    ? const OrderUnitsData(
        orderNumber: 'OM-001149',
        status: 'quoted',
        customerName: '',
        phone: '',
        area: '',
        submittedAtIso: '',
        categoryName: '',
        areaText: '',
        budgetBand: '',
        notes: '',
        signedAtIso: '',
        units: [],
        photoTotal: 0,
        quoteTotal: null,
        paid: 0,
      )
    : const OrderUnitsData(
      orderNumber: 'OM-001149',
      status: 'quoted',
      customerName: 'منى عبد الرحمن',
      phone: '01000000001',
      area: 'المعادي',
      submittedAtIso: '2026-12-17T09:15:00Z',
      categoryName: 'أثاث',
      areaText: 'شقة ١٢٠ م',
      budgetBand: 'medium',
      notes: 'الشقة في الدور التالت',
      signedAtIso: '2026-12-19',
      units: [
        OrderUnitData(
          id: 'u-1',
          name: 'دولاب ٣ ضلفة',
          notes: 'باب مرايا',
          sizeText: '٢٤٠ × ٦٠ × ٢٢٠',
          materialText: 'WD-101 · مصنع النيل',
          colorText: 'أبيض',
          photoPaths: ['a.jpg', 'b.jpg'],
          unlinkedPhotoCount: 0,
          price: 36000,
        ),
        OrderUnitData(
          id: 'u-2',
          name: 'تسريحة',
          notes: '',
          sizeText: '١٢٠ × ٤٥ × ٨٠',
          materialText: 'WD-102 · الشرق للخشب',
          colorText: 'بيج',
          photoPaths: ['c.jpg'],
          unlinkedPhotoCount: 1,
          price: 24000,
        ),
      ],
      photoTotal: 3,
      quoteTotal: 84000,
      paid: 33600,
      transport: 24000,
    );


/// تدفّق الطلب: العقد + الدفعات + إثباتات الدفع + التسليم.
OrderFlow sampleOrderFlow({bool empty = false}) => OrderFlow(
      contract: empty
          ? null
          : {
              'id': 'ct-1',
              'request_id': 'r-1',
              'total_egp': 84000,
              'deposit_egp': 33600,
              'balance_egp': 50400,
              'signed_at': '2026-12-19T10:00:00Z',
              'delivery_date': '2027-01-20',
              'warranty_months': 24,
            },
      payments: empty
          ? const []
          : [
              {
                'id': 'pay-1',
                'kind': 'deposit',
                'amount_egp': 33600,
                'state': 'paid',
                'method': 'instapay',
                'paid_at': '2026-12-19T12:00:00Z',
              },
              {
                'id': 'pay-2',
                'kind': 'balance',
                'amount_egp': 50400,
                'state': 'due',
                'method': null,
                'paid_at': null,
              },
            ],
      proofs: empty
          ? const []
          : [
              {
                'id': 'pf-1',
                'payment_id': 'pay-1',
                'state': 'approved',
                'reference': 'INSTA-88231',
                'storage_path': 'proofs/a.jpg',
              },
            ],
      delivery: empty
          ? null
          : {
              'id': 'd-1',
              'delivered_at': '2027-01-18T10:00:00Z',
              'warranty_end': '2029-01-18',
              'outstanding_amount_egp': 50400,
            },
      depositPercent: 40,
    );

/// محرر عرض السعر.
QuoteBuilderData sampleQuoteBuilder({bool empty = false}) => QuoteBuilderData(
      requestId: 'r-1',
      orderNumber: 'OM-001149',
      customerName: 'منى عبد الرحمن',
      rooms: empty
          ? const []
          : const [
              QuoteRoomOption(name: 'الصالة', requestRoomId: 'u-1'),
              QuoteRoomOption(name: 'غرفة النوم', requestRoomId: 'u-2'),
            ],
      quotes: empty
          ? const []
          : const [
              QuoteSummary(
                quoteId: 'q-1',
                roomName: 'الصالة',
                status: 'sent',
                offerNumber: 'OF-1042',
                total: 60000,
                versionId: 'v-1',
              ),
              // مسودة محفوظة: هي اللي زرار «ابعت» بيشتغل عليها.
              QuoteSummary(
                quoteId: 'q-2',
                roomName: 'غرفة النوم',
                status: 'draft',
                offerNumber: '',
                total: 0,
                versionId: 'v-2',
              ),
            ],
    );

/// محادثة طلب: رسائل العميل والموظف.
Map<String, dynamic>? sampleConversation({bool empty = false}) => empty
    ? null
    : {
        'id': 'c-1',
        'status': 'open',
        'rating': null,
        'request_id': 'r-1',
        'messages': [
          {
            'id': 'm-1',
            'sender_id': 'cust',
            'sender_name': 'منى عبد الرحمن',
            'body': 'مساء الخير، عرض السعر وصلني. ممكن أعرف مدة التنفيذ؟',
            'created_at': '2026-12-20T16:30:00Z',
            'is_staff': false,
          },
          {
            'id': 'm-2',
            'sender_id': 'staff',
            'sender_name': 'أحمد ياسر',
            'body': 'أهلاً منى. التنفيذ ٤ أسابيع من تاريخ التعاقد، والعرض ساري ١٤ يوم.',
            'created_at': '2026-12-20T16:34:00Z',
            'is_staff': true,
          },
        ],
      };


/// مستند عرض السعر زي ما العميل بيشوفه.
Map<String, dynamic> sampleQuoteDoc({bool empty = false}) => empty
    ? const {}
    : {
        'offer_number': 'OF-1042',
        'status': 'sent',
        'pricing_confidence': 'confirmed',
        'items': [
          {
            'title': 'دولاب ٣ ضلفة',
            'basis_line': '٢٤٠ × ٦٠ × ٢٢٠ · كونتر أبيض',
            'quantity': 1,
            'unit': 'قطعة',
            'unit_price': 42000,
            'line_total': 42000,
            'availability_status': 'available',
            'feasibility_status': 'ok',
          },
          {
            'title': 'تسريحة',
            'basis_line': '١٢٠ × ٤٥ × ٨٠ · كونتر بيج',
            'quantity': 1,
            'unit': 'قطعة',
            'unit_price': 18000,
            'line_total': 18000,
            'availability_status': 'available',
            'feasibility_status': 'ok',
          },
        ],
        'materials': [
          {'code': 'WD-101', 'name_ar': 'كونتر أبيض', 'manufacturer': 'مصنع النيل'},
        ],
        'company': {
          'name': 'عمران للأثاث',
          'phone': '0223456789',
          'address': 'القاهرة',
        },
        'subtotal': 60000,
        'transport': 1500,
        'installation': 2500,
        'total': 64000,
        'deposit_egp': 25600,
        'deposit_percent': 40,
        'balance_egp': 38400,
        'valid_until': '2027-01-03',
        'warranty_terms': 'الضمان يغطي عيوب الصناعة والخامات.',
        'execution_period': '٤ أسابيع من التعاقد',
      };


/// وحدة واحدة بكل تفاصيلها.
EmployeeUnit sampleUnit({bool empty = false}) => EmployeeUnit(
      id: 'u-1',
      name: empty ? '' : 'دولاب ٣ ضلفة',
      orderNumber: 'OM-001149',
      customerName: 'منى عبد الرحمن',
      status: 'quoted',
      sizeText: empty ? '—' : '٢٤٠ × ٦٠ × ٢٢٠',
      materialText: empty ? '—' : 'WD-101 · مصنع النيل',
      colorText: empty ? '—' : 'أبيض',
      customerNote: empty ? '' : 'باب مرايا',
      staffNote: empty ? '' : 'الخامة أبيض مطفي',
      unitTotal: empty ? null : 42000,
      photoPaths: empty ? const [] : const ['a.jpg', 'b.jpg'],
    );

/// ردود العميل على المراجعة.
StaffReviewReplies sampleReviewReplies({bool empty = false}) =>
    StaffReviewReplies(
      round: 1,
      reviewedAt: empty ? null : '2026-12-19T10:00:00Z',
      isReviewer: true,
      notes: empty
          ? const []
          : const [
              StaffReviewNote(
                id: 'n-1',
                position: 1,
                body: 'العرض ٢٤٠ سم لكن المساحة ٢٣٠',
                roomName: 'الصالة',
                replyBody: 'تمام، خليها ٢٢٥',
                repliedAt: '2026-12-20T12:00:00Z',
                seen: false,
              ),
              StaffReviewNote(
                id: 'n-2',
                position: 2,
                body: 'العمق ٦٠ مش ٥٥',
                roomName: 'الصالة',
                replyBody: null,
                repliedAt: null,
                seen: false,
              ),
            ],
    );

/// Every data provider the manager/employee/production/resources screens
/// read, overridden with sample rows. Add to this list when a new provider
/// lands, so the whole app keeps rendering in tests.
List<Override> sampleOverrides({StaffSession? session, bool empty = false}) => [
      staffSessionProvider.overrideWith((ref) async => session ?? staffSessionOf()),
      staffPermissionMatrixProvider.overrideWith((ref) async => empty
          ? <String, dynamic>{}
          : {
              'roles': ['owner', 'management', 'expert'],
              'permissions': [
                'manage_staff',
                'publish_stage_photos',
                'handle_complaints',
              ],
              'grants': {
                'owner': [
                  'manage_staff',
                  'publish_stage_photos',
                  'handle_complaints'
                ],
                'management': ['manage_staff', 'publish_stage_photos'],
                'expert': ['handle_complaints'],
              },
            }),
      staffSignedUrlProvider.overrideWith((ref, key) async => ''),
      currentUserIdProvider.overrideWithValue('staff'),
      managerDashboardProvider.overrideWith(
          (ref) async => empty ? <String, dynamic>{} : sampleDashboard()),
      managerOrdersProvider.overrideWith((ref) async => empty ? const [] : sampleOrders()),
      managerOrderProvider.overrideWith(
          (ref, id) async => empty ? <String, dynamic>{} : sampleManagerOrder()),
      quoteItemsProvider.overrideWith(
          (ref, versionId) async => empty ? const [] : sampleQuoteItems()),
      managerTasksProvider.overrideWith((ref) async => empty ? const [] : sampleTasks()),
      managerPaymentsProvider.overrideWith((ref) async => empty ? const [] : samplePayments()),
      managerProofsProvider.overrideWith((ref) async => empty ? const [] : sampleProofs()),
      managerQuotesProvider.overrideWith((ref) async => empty ? const [] : sampleQuotes()),
      managerQuoteMarginsProvider.overrideWith((ref) async => empty
          ? <String, double?>{}
          : {'q-1': 21.9, 'q-2': 20.0}),
      quoteMarginsProvider.overrideWith(
          (ref, versionId) async => empty ? null : sampleQuoteMargins()),
      managerDeliveriesProvider.overrideWith((ref) async => empty ? const [] : sampleDeliveries()),
      managerWarrantiesProvider.overrideWith((ref) async => empty ? const [] : sampleWarranties()),
      managerRefundsProvider.overrideWith((ref) async => empty ? const [] : sampleRefunds()),
      managerBookingsProvider.overrideWith((ref) async => empty ? const [] : sampleBookings()),
      managerSlotsProvider.overrideWith((ref) async => empty ? const [] : sampleSlots()),
      managerConversationsProvider.overrideWith((ref) async => empty ? const [] : sampleConversations()),
      managerCustomersProvider.overrideWith((ref) async => empty ? const [] : sampleCustomers()),
      managerStaffProvider.overrideWith((ref) async => empty ? const [] : sampleStaff()),
      staffOpenTasksProvider.overrideWith((ref, id) async => empty ? 0 : 3),
      latePenaltyPercentProvider.overrideWith((ref) async => empty ? null : 1.0),
      managerProductionProvider.overrideWith((ref) async => empty ? const [] : sampleProduction()),
      managerReportPaymentsProvider.overrideWith((ref) async => empty ? const [] : samplePayments()),
      managerWorkingHoursProvider.overrideWith((ref) async => const []),
      auditLogProvider.overrideWith((ref) async => empty ? const [] : sampleAudit()),
      openResetRequestsProvider.overrideWith((ref) async => const []),
      myOpenResetRequestProvider.overrideWith((ref) async => const {}),
      appConfigProvider.overrideWith((ref) async => empty
          ? <String, dynamic>{}
          : <String, dynamic>{
              'workshop_phone': '0223456789',
              'workshop_phone_2': '01000000000',
              'payment_support_whatsapp': '01000000000',
              'maintenance_mode': false,
              'maintenance_message_ar': 'الورشة بتتحدث النهاردة',
              'min_staff_app_build': 214,
              'late_penalty_percent_per_week': 1,
              'contract_lead_days': 25,
              'contract_warranty_months': 12,
              'contract_replacement_days': 14,
              'quote_valid_days': 15,
              'quote_terms_ar': '١. نطاق العرض: يشمل البنود المكتوبة فيه فقط.',
              'payment_vodafone_number': '01000000000',
              'payment_instapay_address': 'omran@instapay',
              'payment_workshop_address_ar': 'الورشة — السادس من أكتوبر',
              'payment_workshop_hours_ar': 'من ٩ لـ٦ ما عدا الجمعة',
              'workshop_name_ar': 'عمران',
              'payment_instructions_ar': 'حوّل على رقم فودافون كاش وابعت الإثبات',
            }),
      employeeOrdersProvider.overrideWith((ref) async => empty ? const [] : sampleOrders()),
      customerPriorOrdersProvider.overrideWith((ref, key) async => 2),
      employeeOrderDetailProvider.overrideWith((ref, id) async =>
          sampleOrderDetail(
              empty: empty,
              orderOverride: id == 'r-delivered'
                  ? sampleOrder(
                      id: 'r-delivered',
                      number: 'OM-001164',
                      status: 'delivered',
                      total: 84000,
                      paid: 84000)
                  : null)),
      employeeOrderUnitsProvider.overrideWith(
          (ref, id) async => sampleOrderUnits(empty: empty)),
      employeeOrdersBoardProvider
          .overrideWith((ref) async => empty ? const [] : sampleBoardRows()),
      employeeComplaintsProvider.overrideWith((ref) async => empty ? const [] : sampleComplaints()),
      employeeConversationsProvider.overrideWith((ref) async => empty ? const [] : sampleConversations()),
      employeeNotificationsProvider.overrideWith(
          (ref) async => empty ? const [] : sampleNotifications()),
      employeeTasksProvider.overrideWith((ref) async => empty ? const [] : sampleTasks()),
      verificationsProvider.overrideWith((ref) async => empty ? const [] : sampleVerifications()),
      employeeMaterialsProvider.overrideWith((ref) async => const []),
      orderPhotoCountProvider.overrideWith((ref, id) async => 3),
      orderFlowProvider.overrideWith((ref, id) async => sampleOrderFlow(empty: empty)),
      staffQuoteDocForVersionProvider
          .overrideWith((ref, id) async => sampleQuoteDoc(empty: empty)),
      // نفس شكل employeeReviewProvider الحقيقي: review + notes + changes.
      employeeReviewProvider.overrideWith((ref, id) async => empty
          ? <String, dynamic>{}
          : {
              'review': {
                'id': 'rv-1',
                'round': 2,
                'reviewed_at': '2026-12-19T10:00:00Z',
              },
              'notes': [
                {'position': 1, 'body_ar': 'المقاسات متسقة والمساحة كافية'},
                {'position': 2, 'body_ar': 'اللون غامق عن اللي في الصورة'},
              ],
              'changes': [
                {
                  'from_ar': 'عرض الدولاب ٢٠٠ سم',
                  'to_ar': 'عرض الدولاب ٢٤٠ سم',
                  'saving_egp': 0,
                  'state': 'pending',
                  'decided_at': null,
                  'decided_note': null,
                },
                {
                  'from_ar': 'خامة MDF',
                  'to_ar': 'خامة كونتر',
                  'saving_egp': 1500,
                  'state': 'accepted',
                  'decided_at': '2026-12-20T09:00:00Z',
                  'decided_note': 'العميل وافق',
                },
              ],
            }),
      quoteVersionChecksProvider
          .overrideWith((ref, id) async => const <Map<String, dynamic>>[]),
      quoteBuilderProvider
          .overrideWith((ref, id) async => sampleQuoteBuilder(empty: empty)),
      requestConversationProvider
          .overrideWith((ref, id) async => sampleConversation(empty: empty)),
      generalConversationProvider
          .overrideWith((ref, id) async => sampleConversation(empty: empty)),
      employeeUnitProvider
          .overrideWith((ref, unitRef) async => sampleUnit(empty: empty)),
      staffReviewRepliesProvider
          .overrideWith((ref, id) async => sampleReviewReplies(empty: empty)),
      unitSpecsProvider.overrideWith((ref, unitRef) async => empty
          ? const UnitSpecs(
              name: 'وحدة', fields: {}, notes: '', staffNote: '', placeReady: '')
          : const UnitSpecs(
              name: 'دولاب ٣ ضلفة',
              fields: {
                'width': {'label': 'العرض', 'value_cm': 240},
                'depth': {'label': 'العمق', 'value_cm': 60},
                'height': {'label': 'الارتفاع', 'value_cm': 220},
              },
              notes: 'لازم يتفكك قبل الدخول',
              staffNote: 'الخامة أبيض مطفي',
              placeReady: 'ready',
            )),
      productionOrdersProvider
          .overrideWith((ref) async => empty ? const [] : sampleProductionOrders()),
      productionOrderProvider.overrideWith((ref, id) async => empty
          ? <String, dynamic>{}
          : {
              'order': {'order_number': 'OM-001150', 'status': 'in_production'},
              'customer_name': 'كريم سيد',
              'contract': {'delivery_date': '2026-12-24'},
              // نفس أسماء القاعدة (migration ٢٣) وبنفس عطل الـposition
              // المعكوس اللي اتلاقى على الديف — عشان الترتيب يتغطى بالتست.
              // ٣ مراحل بس (قرار أحمد): تصنيع، تشطيب، تسليم.
              'stage_defs': [
                {'key': 'manufacturing', 'name_ar': 'قيد التصنيع', 'position': 1},
                {'key': 'finishing', 'name_ar': 'التشطيب', 'position': 2},
                {'key': 'handover', 'name_ar': 'التسليم', 'position': 3},
              ],
              'stage_by_key': {
                'manufacturing': {'stage_key': 'manufacturing', 'happened_on': '2026-12-18'},
              },
              'stage_names': {
                'manufacturing': 'قيد التصنيع',
                'finishing': 'التشطيب',
                'handover': 'التسليم',
              },
              'photo_count_by_stage': {'in_workshop': 2, 'manufacturing': 4},
              'stage_photos': {'manufacturing': ['a.jpg', 'b.jpg']},
              'items': [
                {'title': 'دولاب ٣ ضلفة', 'qty': 1, 'unit': 'قطعة'},
              ],
              'drawings': [],
            }),
      productionNotificationsProvider.overrideWith(
          (ref) async => empty ? const [] : sampleNotifications()),
      resourcesCatalogProvider.overrideWith((ref) async => empty
          ? <String, dynamic>{'manufacturers': const [], 'materials': const []}
          : sampleCatalog()),
    ];

/// رد `staff_quote_margins`: بنود بهوامشها + إجماليات.
QuoteMargins sampleQuoteMargins() => quoteMarginsFromJson({
      'version_id': 'v-1',
      'status': 'sent',
      'can_view_cost': true,
      'margin_hidden': null,
      'items': [
        {
          'item_id': 'qi-1',
          'title': 'دولاب ٣ ضلفة',
          'qty': 2,
          'unit_price': 18000,
          'line_total': 36000,
          'unit_cost': 13000,
          'cost_total': 26000,
          'margin_egp': 10000,
          'margin_percent': 27.78,
          'cost_known': true,
        },
        {
          'item_id': 'qi-2',
          'title': 'مكتبة حائط',
          'qty': 1,
          'unit_price': 24000,
          'line_total': 24000,
          'unit_cost': null,
          'cost_total': null,
          'margin_egp': 24000,
          'margin_percent': null,
          'cost_known': false,
        },
      ],
      'totals': {
        'items_revenue': 60000,
        'transport': 3000,
        'installation': 2000,
        'revenue_total': 65000,
        'items_cost': 26000,
        'margin_egp': 39000,
        'margin_percent': 60.0,
        'items_without_cost': 1,
        'cost_coverage': 'items_only',
      },
    });

/// نفس شكل quoteItemsProvider: quote_items للنسخة + تكلفة الوحدة للمدير.
List<Map<String, dynamic>> sampleQuoteItems() => [
      {
        'id': 'qi-1',
        'kind': 'material',
        'title': 'خشب MDF ١٨ مم',
        'qty': 4,
        'unit': 'لوح',
        'unit_price': 1200,
        'line_total': 4800,
        'color_id': null,
        'availability_status': 'available_in_stock',
        'feasibility_status': 'feasible',
      },
      {
        'id': 'qi-2',
        'kind': 'material',
        'title': 'قماش كتان',
        'qty': 12,
        'unit': 'متر',
        'unit_price': 450,
        'line_total': 5400,
        'color_id': null,
        'availability_status': 'available_from_supplier',
        'feasibility_status': 'feasible',
      },
      {
        'id': 'qi-3',
        'kind': 'installation',
        'title': 'تركيب وفك',
        'qty': 1,
        'unit': 'خدمة',
        'unit_price': 3500,
        'line_total': 3500,
        'color_id': null,
        'availability_status': null,
        'feasibility_status': 'feasible',
      },
    ];

/// نفس شكل managerOrderProvider: order + category_name + customer_name +
/// phone + area + quote_total + paid + payments + photos + booking.
Map<String, dynamic> sampleManagerOrder() => {
      'order': {
        'id': 'r-1',
        'order_number': 'OM-001149',
        'status': 'in_production',
        'customer_id': 'c-1',
        'category_id': 'cat-1',
        'size_mode': 'custom',
        'width_cm': 500,
        'depth_cm': 40,
        'height_cm': null,
        'area_text': 'شقة ١٢٠ م',
        'notes': 'العميل عايز لون غامق',
        'budget_min': 70000,
        'budget_max': 90000,
        'level': null,
        'place_ready': 'ready',
        'budget_band': null,
        'needs': <String>[],
        'priorities': <String>[],
        'created_at': '2026-12-10T09:00:00Z',
        'submitted_at': '2026-12-10T09:30:00Z',
        'warranty_months': 12,
      },
      'category_name': 'صالون',
      'customer_name': 'منى عبد الرحمن',
      'phone': '01000000001',
      'area': 'شقة ١٢٠ م',
      'quote': {'id': 'q-1', 'current_version_id': 'v-2'},
      'version': {
        'id': 'v-2',
        'version_no': 2,
        'status': 'sent',
        'total': 84000,
        'valid_until': '2026-12-30',
        'deposit_percent': 40,
        'deposit_egp': 33600,
      },
      'versions': [
        {
          'id': 'v-2',
          'version_no': 2,
          'status': 'sent',
          'total': 84000,
          'valid_until': '2026-12-30',
          'deposit_percent': 40,
          'deposit_egp': 33600,
        },
        {
          'id': 'v-1',
          'version_no': 1,
          'status': 'superseded',
          'total': 88000,
          'valid_until': '2026-12-10',
          'deposit_percent': 40,
          'deposit_egp': 35200,
        },
      ],
      'quote_total': 84000.0,
      'paid': 33600.0,
      'payments': [
        {'id': 'p-1', 'kind': 'deposit', 'amount_egp': 33600, 'state': 'paid'},
      ],
      'photos': [
        {'id': 'ph-1', 'storage_path': 'u/1.jpg'},
      ],
      'history': const [],
      'contract': {
        'id': 'ct-1',
        'contract_number': 'CT-OM001149',
        'total_egp': 84000,
        'deposit_egp': 33600,
        'balance_egp': 50400,
        'product_line_ar': 'صالون + سفرة',
        'lead_days': 25,
        'delivery_date': '2027-01-15',
        'warranty_months': 12,
        'replacement_days': 14,
        'signed_at': '2026-12-12T10:00:00Z',
        'issued_at': '2026-12-11T10:00:00Z',
      },
      'booking': {
        'scheduled_at': '2026-12-15T11:00:00Z',
        'status': 'confirmed',
      },
    };

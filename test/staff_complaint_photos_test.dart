import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/core/theme/theme.dart';
import 'package:omran_staff/presentation/staff/employee/employee_comm_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_repository.dart';
import 'package:omran_staff/presentation/staff/manager/manager_comms_screens.dart';
import 'package:omran_staff/presentation/staff/staff_labels.dart';
import 'package:omran_staff/presentation/staff/staff_overlays.dart';
import 'package:omran_staff/presentation/staff/staff_photo_gallery.dart';

Map<String, dynamic> _complaint({
  Object? photos,
  String kind = 'quality',
  String status = 'open',
}) =>
    {
      'id': 'c1',
      'kind': kind,
      'order_number': 'OM-1042',
      'description': 'الدهان فيه خطوط',
      'photo_paths': photos,
      'status': status,
      'created_at': '2026-12-19T10:00:00Z',
      'staff_note': null,
    };

Widget _app(
  List<Map<String, dynamic>> complaints, {
  bool signUrls = false,
  bool failSignUrls = false,
  Widget screen = const EmployeeComplaintsScreen(),
}) =>
    ProviderScope(
      overrides: [
        employeeComplaintsProvider.overrideWith((ref) async => complaints),
        if (signUrls)
          staffSignedUrlProvider.overrideWith(
              (ref, key) async => 'https://example.invalid/$key.jpg'),
        if (failSignUrls)
          staffSignedUrlProvider.overrideWith(
              (ref, key) async => throw Exception('missing')),
      ],
      child: MaterialApp(
        theme: buildStaffTheme(
            const Sizes(width: 412, height: 844, scale: 1, textScale: 1)),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(412, 2400)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: screen,
          ),
        ),
      ),
    );

void main() {
  group('مسارات صور الشكوى', () {
    test('بيقرا مصفوفة النصوص', () {
      expect(
        complaintPhotoPaths(['uid/a.jpg', 'uid/b.jpg']),
        ['uid/a.jpg', 'uid/b.jpg'],
      );
    });

    test('بيتجاهل الفاضي وغير النص', () {
      expect(
        complaintPhotoPaths(['uid/a.jpg', '  ', 12, null, 'uid/b.jpg ']),
        ['uid/a.jpg', 'uid/b.jpg'],
      );
    });

    test('شكوى من غير صور', () {
      expect(complaintPhotoPaths(null), isEmpty);
      expect(complaintPhotoPaths(const []), isEmpty);
      expect(complaintPhotoPaths('uid/a.jpg'), isEmpty);
      expect(complaintPhotoPaths({'a': 1}), isEmpty);
    });
  });

  group('شاشة الشكاوى', () {
    testWidgets('صور الشكوى بتظهر مصغّرات من bucket الشكاوى', (tester) async {
      await tester.pumpWidget(_app([
        _complaint(photos: ['uid/a.jpg', 'uid/b.jpg']),
      ]));
      await tester.pump();

      final grid = tester.widget<StaffRemotePhotoGrid>(
        find.byType(StaffRemotePhotoGrid),
      );
      expect(grid.bucket, 'complaint-media');
      expect(grid.paths, ['uid/a.jpg', 'uid/b.jpg']);
      expect(find.byType(StaffPhotoSlot), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('الصورة اللي مش بتحمّل ما بتكسرش الشاشة', (tester) async {
      await tester.pumpWidget(_app(
        [
          _complaint(photos: ['uid/missing.jpg']),
        ],
        failSignUrls: true,
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(StaffRemotePhotoGrid), findsOneWidget);
      expect(find.byType(StaffPhotoSlot), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('شكوى من غير صور مافيهاش شبكة صور', (tester) async {
      await tester.pumpWidget(_app([_complaint(photos: const [])]));
      await tester.pump();

      expect(find.byType(StaffRemotePhotoGrid), findsNothing);
      expect(find.text('الدهان فيه خطوط'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('الصورة بتتفتح بالحجم الكامل', (tester) async {
      await tester.pumpWidget(_app(
        [
          _complaint(photos: ['uid/a.jpg']),
        ],
        signUrls: true,
      ));
      await tester.pump();

      await tester.tap(find.byType(StaffPhotoSlot).first);
      await tester.pumpAndSettle();

      expect(find.byType(StaffPhotoViewerScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('شاشة شكاوى المدير', () {
    testWidgets('عمود الصور بيعرض العدد', (tester) async {
      await tester.pumpWidget(_app(
        [
          _complaint(photos: ['uid/a.jpg', 'uid/b.jpg']),
          _complaint(photos: const []),
        ],
        screen: const ManagerComplaintsScreen(),
      ));
      await tester.pump();

      expect(find.text('الصور'), findsOneWidget);
      expect(find.text('٢'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('الضغط على الشكوى بيفتح صورها', (tester) async {
      await tester.pumpWidget(_app(
        [
          _complaint(photos: ['uid/a.jpg', 'uid/b.jpg']),
        ],
        failSignUrls: true,
        screen: const ManagerComplaintsScreen(),
      ));
      await tester.pump();

      await tester.tap(find.textContaining('الدهان فيه خطوط').first);
      await tester.pumpAndSettle();

      expect(find.byType(ManagerComplaintScreen), findsOneWidget);
      final grid = tester.widget<StaffRemotePhotoGrid>(
        find.byType(StaffRemotePhotoGrid),
      );
      expect(grid.bucket, 'complaint-media');
      expect(grid.paths, ['uid/a.jpg', 'uid/b.jpg']);
      expect(find.byType(StaffPhotoSlot), findsNWidgets(2));
      expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('شكوى من غير صور مافيهاش شبكة في التفاصيل', (tester) async {
      await tester.pumpWidget(_app(
        [_complaint(photos: const [])],
        screen: const ManagerComplaintsScreen(),
      ));
      await tester.pump();

      await tester.tap(find.textContaining('الدهان فيه خطوط').first);
      await tester.pumpAndSettle();

      expect(find.byType(ManagerComplaintScreen), findsOneWidget);
      expect(find.byType(StaffRemotePhotoGrid), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('تسميات الشكوى بالعربي', () {
    test('كل حالة ليها تسمية عربية', () {
      expect(complaintStatusAr('open'), 'مفتوحة');
      expect(complaintStatusAr('in_progress'), 'قيد المعالجة');
      expect(complaintStatusAr('resolved'), 'اتحلّت');
      expect(complaintStatusAr('closed'), 'مقفولة');
      for (final s in ['open', 'in_progress', 'resolved', 'closed']) {
        expect(complaintStatusAr(s), isNot(s));
      }
    });

    test('حالة غريبة بتظهر شرطة مش القيمة الخام', () {
      expect(complaintStatusAr('escalated'), '—');
      expect(complaintStatusAr(null), '—');
    });

    test('كل نوع ليها تسمية عربية', () {
      expect(complaintKindAr('quality'), 'جودة');
      expect(complaintKindAr('delay'), 'تأخير');
      expect(complaintKindAr('price'), 'سعر');
      expect(complaintKindAr('delivery'), 'تسليم');
      expect(complaintKindAr('installation'), 'تركيب');
      expect(complaintKindAr('other'), 'أخرى');
    });

    test('الأنواع اللي بيبعتها تطبيق العميل بتظهر زي ما هي', () {
      for (final k in [
        'الطلب متأخر',
        'المنتج فيه عيب',
        'المقاسات غلط',
        'مشكلة في الدفع',
        'مشكلة في التركيب',
        'صيانة',
        'حاجة تانية',
      ]) {
        expect(complaintKindAr(k), k);
      }
    });

    test('نوع لاتيني مش معروف ما بيظهرش خام', () {
      expect(complaintKindAr('warranty_claim'), 'أخرى');
      expect(complaintKindAr('newKind'), 'أخرى');
      expect(complaintKindAr(''), '—');
      expect(complaintKindAr(null), '—');
    });
  });

  group('جدول شكاوى المدير', () {
    testWidgets('النوع والحالة بالعربي في الجدول', (tester) async {
      await tester.pumpWidget(_app(
        [
          _complaint(photos: const [], kind: 'quality', status: 'in_progress'),
        ],
        screen: const ManagerComplaintsScreen(),
      ));
      await tester.pump();

      expect(find.textContaining('جودة'), findsOneWidget);
      expect(find.text('قيد المعالجة'), findsOneWidget);
      expect(find.text('quality'), findsNothing);
      expect(find.text('in_progress'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

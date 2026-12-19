import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/manager/manager_staff_account_screens.dart';
import 'package:omran_staff/presentation/staff/employee/employee_stages_screens.dart';
import 'package:omran_staff/presentation/staff/staff_money_rules.dart';

void main() {
  group('اسم المستخدم', () {
    test('حروف صغيرة وأرقام ونقط وشرطة بيعدي', () {
      expect(staffUsernameValid('ahmed'), isTrue);
      expect(staffUsernameValid('ahmed.yasser'), isTrue);
      expect(staffUsernameValid('ahmed_2015'), isTrue);
      expect(staffUsernameValid('a-1'), isTrue);
    });

    test('حروف كابيتال بتتحول صغيرة فبتعدي', () {
      expect(staffUsernameValid('AhmedYasser'), isTrue);
      expect(staffUsernameValid('  ahmed  '), isTrue);
    });

    test('أقل من ٣ أو أكتر من ٣٢ بيرجع غلط', () {
      expect(staffUsernameValid('ab'), isFalse);
      expect(staffUsernameValid(''), isFalse);
      expect(staffUsernameValid('a' * 33), isFalse);
    });

    test('مسافات جوه أو رموز أو عربي بيرجع غلط', () {
      expect(staffUsernameValid('ah med'), isFalse);
      expect(staffUsernameValid('ahmed@mail'), isFalse);
      expect(staffUsernameValid('أحمد'), isFalse);
      expect(staffUsernameValid('ahmed!'), isFalse);
    });
  });

  group('حرس الصلاحيات', () {
    StaffSession session(Set<String> permissions, {bool loaded = true}) =>
        StaffSession(
          userId: 'u1',
          fullName: 'أحمد',
          email: 'a@b.c',
          employeeCode: 'E1',
          roles: const ['expert'],
          area: 'employee',
          permissions: permissions,
          permissionsLoaded: loaded,
        );

    test('المفتاح الموجود بيعدي والمش موجود بيقفل', () {
      final s = session({'issue_quote'});
      expect(s.can('issue_quote'), isTrue);
      expect(s.can('manage_staff'), isFalse);
    });

    test('قراءة فشلت: القراءة تفتح والكتابة تتقفل', () {
      final s = session(const {}, loaded: false);
      expect(s.can('manage_staff'), isFalse);
      expect(s.canRead('manage_staff'), isTrue);
      expect(s.permissionsWarning, contains('مش قادرين'));
    });

    test('مصفوفة فاضية: القراءة تفتح والكتابة تتقفل ورسالة الدور', () {
      final s = session(const {});
      expect(s.can('manage_staff'), isFalse);
      expect(s.canRead('manage_staff'), isTrue);
      expect(s.permissionsWarning, contains('مش متظبطة'));
    });

    test('صلاحيات معروفة: مفيش رسالة والحراسة شغالة', () {
      final s = session({'view_margin', 'record_payment'});
      expect(s.permissionsWarning, isNull);
      expect(s.can('view_margin'), isTrue);
      expect(s.canRead('view_margin'), isTrue);
      expect(s.can('view_financials'), isFalse);
      expect(s.canRead('view_financials'), isFalse);
    });
  });

  group('نسب الدفعات التلاتة', () {
    test('من غير مقدم بيرجع ٤٠/٣٠/٣٠', () {
      final s = paymentSplitFor(null);
      expect([s.first, s.making, s.delivery], [40, 30, 30]);
      expect(s.total, 100);
    });

    test('مقدم ٣٠ بيوزع الباقي ٣٥/٣٥', () {
      final s = paymentSplitFor(30);
      expect([s.first, s.making, s.delivery], [30, 35, 35]);
      expect(s.total, 100);
    });

    test('مقدم ٢٠ بيوزع ٤٠/٤٠', () {
      final s = paymentSplitFor(20);
      expect([s.first, s.making, s.delivery], [20, 40, 40]);
    });

    test('مقدم ٢٥ بيرجع مجموع ١٠٠ من غير كسور', () {
      final s = paymentSplitFor(25);
      expect(s.total, 100);
      expect(s.making + s.delivery, 75);
    });

    test('مقدم مش صالح بيرجع للافتراضي', () {
      expect(paymentSplitFor(0).first, 40);
      expect(paymentSplitFor(-5).first, 40);
      expect(paymentSplitFor(50).first, 40);
      expect(paymentSplitFor(90).first, 40);
    });

    test('كل النسب اللي بتتقبل مجموعها ١٠٠ ومفيش صفر', () {
      for (var p = 1; p <= 40; p++) {
        final s = paymentSplitFor(p);
        expect(s.total, 100, reason: 'مقدم $p');
        expect(s.first > 0 && s.making > 0 && s.delivery > 0, isTrue,
            reason: 'مقدم $p');
      }
    });
  });

  group('شرط صور التسليم', () {
    test('من غير صور التسليم مقفول', () {
      expect(deliveryNeedsPhotos(0), isTrue);
    });

    test('صورة واحدة تكفي', () {
      expect(deliveryNeedsPhotos(1), isFalse);
      expect(deliveryNeedsPhotos(7), isFalse);
    });

    test('وهو لسه بيعد الصور بيفضل مقفول', () {
      expect(deliveryNeedsPhotos(null), isTrue);
    });
  });
}

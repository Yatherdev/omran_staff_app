import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';
import 'package:omran_staff/presentation/staff/manager/manager_staff_account_screens.dart';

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
}

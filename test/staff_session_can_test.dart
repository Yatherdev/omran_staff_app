// حارس الصلاحيات: لما القراءة تفشل، الأفعال بتتقفل والقراءة بتفضل مفتوحة.
//
// القاعدة اللي بيحميها: «إخفاء الزرار مش حماية» — بس الظهور الغلط للزرار
// برضه غلط. لو ماعرفناش صلاحيات الموظف، مانفتحش له فعل كتابة.

import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/presentation/staff/auth/staff_session.dart';

StaffSession _session({
  Set<String> permissions = const <String>{},
  bool loaded = true,
}) =>
    StaffSession(
      userId: 'u-1',
      fullName: 'موظف',
      email: 's@omran.test',
      employeeCode: 'OM-1',
      roles: const ['expert'],
      area: 'employee',
      permissions: permissions,
      permissionsLoaded: loaded,
    );

void main() {
  test('الصلاحيات مش معروفة: كل فعل كتابة مقفول', () {
    final s = _session(loaded: false);
    for (final key in StaffSession.actionKeys) {
      expect(s.can(key), isFalse, reason: 'الفعل $key اتفتح والصلاحيات مجهولة');
    }
  });

  test('الصلاحيات مش معروفة: القراءة بتفضل مفتوحة', () {
    final s = _session(loaded: false);
    expect(s.can('view_all_orders'), isTrue);
    expect(s.can('view_own_queue'), isTrue);
    expect(s.can('view_financials'), isTrue);
  });

  test('الصلاحيات معروفة: المفتاح الموجود بيفتح والغايب بيقفل', () {
    final s = _session(permissions: const {'issue_quote'});
    expect(s.can('issue_quote'), isTrue);
    expect(s.can('close_order'), isFalse);
    expect(s.can('manage_production'), isFalse);
  });

  test('دور مفاتيحه قراءة بس: مفيش فعل واحد بيفتح', () {
    final s = _session(permissions: const {
      'view_all_orders',
      'view_financials',
      'view_margin',
    });
    for (final key in StaffSession.actionKeys) {
      expect(s.can(key), isFalse, reason: 'دور القراءة فتح الفعل $key');
    }
  });

  test('كل مفاتيح القراءة برّه قايمة الأفعال', () {
    for (final key in const [
      'view_all_orders',
      'view_own_queue',
      'view_all_customers',
      'view_financials',
      'view_margin',
      'view_purchase_price',
      'delivery_outstanding',
    ]) {
      expect(StaffSession.actionKeys.contains(key), isFalse,
          reason: '$key مفتاح قراءة ومتحسب فعل');
    }
  });
}

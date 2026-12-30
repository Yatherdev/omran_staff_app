// الدخول: كل رفض بيرجع نفس النص، والحساب الموقوف مش فرق عن كلمة سر غلط.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:omran_staff/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('نص فشل الدخول', () {
    const generic = 'اسم المستخدم أو كلمة السر غلط';

    test('كلمة سر غلط = اسم مش موجود = حساب موقوف', () {
      final wrong = staffLoginFailureText(
        const AuthException('Invalid login credentials', statusCode: '400'),
      );
      final unknown = staffLoginFailureText(
        const AuthException('Invalid login credentials', statusCode: '400'),
      );
      final banned = staffLoginFailureText(
        const AuthException('User is banned', statusCode: '400'),
      );

      expect(wrong, generic);
      expect(unknown, generic);
      expect(banned, generic);
    });

    test('الحساب الموقوف مش بيقول إنه موقوف', () {
      final banned = staffLoginFailureText(
        const AuthException('User is banned', statusCode: '400'),
      );
      expect(banned.contains('موقوف'), isFalse);
      expect(banned.contains('متوقف'), isFalse);
    });

    test('الإيميل مش متأكد بيبقى نفس الرد كمان', () {
      expect(
        staffLoginFailureText(
          const AuthException('Email not confirmed', statusCode: '400'),
        ),
        generic,
      );
    });

    test('الشبكة ليها نصها — مش رد على بيانات الدخول', () {
      expect(
        staffLoginFailureText(Exception('SocketException: Failed host lookup')),
        'مفيش اتصال بالإنترنت — اتأكد من الشبكة وجرّب تاني',
      );
      expect(
        staffLoginFailureText(TimeoutException('slow')),
        'السيرفر مش بيرد — جرّب بعد شوية',
      );
    });

    test('خطأ سيرفر مش بيانات غلط', () {
      expect(
        staffLoginFailureText(
          const AuthException('Database error saving new user', statusCode: '500'),
        ),
        'حصل خطأ في الدخول — جرّب تاني',
      );
    });

    test('الحد: رسالة الانتظار', () {
      final e = const PostgrestException(
        message: 'too_many_attempts',
        code: 'P0001',
      );
      expect(staffLoginRateLimited(e), isTrue);
      expect(
        staffLoginFailureText(e),
        'محاولات دخول كتير — استنى ربع ساعة وجرّب تاني',
      );
    });

    test('فشل عادي مش بيتحسب حد', () {
      expect(
        staffLoginRateLimited(const AuthException('Invalid login credentials')),
        isFalse,
      );
    });
  });

  group('الإيميل اللي بيتحسب محليًا', () {
    test('نفس القاعدة اللي في القاعدة', () {
      expect(staffEmailFor('Owner1'), 'owner1@staff.omran.app');
      expect(staffEmailFor('owner@omran.com'), 'owner@omran.com');
    });
  });
}

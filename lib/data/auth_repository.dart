import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Single place that talks to Supabase Auth and the profiles table.
/// Repositories stay thin; screens never call Supabase directly.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  SupabaseClient get client => _client;

  Stream<AuthState> get authStates => _client.auth.onAuthStateChange;

  String? get currentUserId => _client.auth.currentUser?.id;

  bool get isSignedIn => _client.auth.currentSession != null;

  /// Sends the SMS OTP. [phone] must be E.164, e.g. +201012345678.
  Future<void> sendOtp(String phone) =>
      _client.auth.signInWithOtp(phone: phone);

  Future<AuthResponse> verifyOtp(String phone, String token) =>
      _client.auth.verifyOTP(type: OtpType.sms, phone: phone, token: token);

  /// Email + password sign-in (alternative to phone OTP).
  Future<AuthResponse> signInWithEmail(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  /// اللي الموظف بيكتبه في خانة الدخول → الإيميل اللي الحساب متسجل بيه.
  ///
  /// فيه `@` يعني إيميل (المالك والحسابات القديمة) وبنرجّعه زي ما هو. غير كده
  /// اسم مستخدم، وإيميله `username@staff.omran.app` — بيتحسب هنا في التطبيق
  /// من غير أي نداء للقاعدة.
  Future<String?> staffLoginEmailFor(String identifier) async {
    final email = staffEmailFor(identifier);
    return email.isEmpty ? null : email;
  }

  /// حد المحاولات قبل الدخول (staff_login_guard).
  ///
  /// بيسجّل المحاولة في القاعدة وبيرمي لو الموظف عدّى الحد. لو الدالة مش
  /// موجودة (التطبيق اتحدّث قبل ما الميجريشن تتطبق) أو الشبكة وقعت، بنكمّل:
  /// الحراسة مش سبب يمنع موظف من الدخول. اللي بيوقف فعلًا هو الحد نفسه.
  Future<void> staffLoginGuard(String identifier) async {
    final username = identifier.trim().toLowerCase();
    if (username.isEmpty) return;
    try {
      await _client
          .rpc<dynamic>('staff_login_guard', params: {'p_username': username})
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      if (staffLoginRateLimited(e)) rethrow;
    }
  }

  /// فحص الدخول على السيرفر قبل أي جلسة.
  ///
  /// بيرجّع: ok (كلمة السر صح والحساب شغّال) / suspended (كلمة السر صح
  /// والحساب موقوف) / invalid (الاسم مش موجود أو كلمة السر غلط) /
  /// unverified (الدالة مش موجودة أو الهاش مش مقروء: القرار لسيرفر المصادقة).
  ///
  /// الاسم المش موجود وكلمة السر الغلط بيرجعوا invalid بنفس الشكل، والحساب
  /// الموقوف مبيتقاله إنه موقوف غير لما يثبت إنه صاحبه.
  Future<String> staffLoginCheck(String identifier, String password) async {
    final username = identifier.trim().toLowerCase();
    if (username.isEmpty) return 'invalid';
    try {
      final res = await _client.rpc<dynamic>('staff_login_check', params: {
        'p_username': username,
        'p_password': password,
      }).timeout(const Duration(seconds: 8));
      final state = (res ?? '').toString().trim();
      return state.isEmpty ? 'unverified' : state;
    } catch (e) {
      if (staffLoginRateLimited(e)) rethrow;
      return 'unverified';
    }
  }

  /// بعد دخول ناجح: بيمسح محاولات صاحب الجلسة عشان العدّاد ميتراكمش عليه.
  /// فشلها مش مشكلة — الدخول تم خلاص.
  Future<void> staffLoginReset() async {
    try {
      await _client
          .rpc<dynamic>('staff_login_reset')
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // مش موظف، أو الشبكة وقعت: مفيش حاجة نعملها.
    }
  }

  /// Deep link the email confirmation redirects back into the app.
  /// Must be whitelisted in Supabase -> Authentication -> URL Configuration.
  static const String emailRedirectTo = 'omran://auth-callback';

  /// Auth v2 deep links (spec 7c). Unused in the staff app — password
  /// reset is handled by the manager, not self-service.
  static const String confirmRedirectTo = 'omranstaff://auth/confirm';
  static const String resetRedirectTo = 'omranstaff://auth/reset';
  static const String oauthRedirectTo = 'omranstaff://auth/callback';

  /// Email + password sign-up. The handle_new_user trigger creates the
  /// customer profile; full_name is collected on A2 and passed through.
  Future<AuthResponse> signUpWithEmail(
    String email,
    String password, {
    String? fullName,
  }) =>
      _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: confirmRedirectTo,
        data: {
          'kind': 'customer',
          if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
        },
      );

  /// A4: verify the six-digit signup code.
  Future<AuthResponse> verifyEmailOtp(String email, String token) =>
      _client.auth.verifyOTP(type: OtpType.signup, token: token, email: email);

  /// A4: resend the signup code and restart its countdown on screen.
  Future<void> resendSignupOtp(String email) =>
      _client.auth.resend(type: OtpType.signup, email: email);

  /// A3: ask Supabase to mail a recovery link to [email].
  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: resetRedirectTo);

  /// True while the live session is a recovery session (password reset).
  /// The router must not bounce /auth/reset to /home while this is set.
  static bool recoverySessionActive = false;

  /// Email links carry token_hash — verify without the 6-digit code.
  /// Returns true on success.
  Future<bool> verifyEmailLink({
    required OtpType type,
    required String tokenHash,
  }) async {
    try {
      await _client.auth.verifyOTP(
        type: type,
        tokenHash: tokenHash,
      ).timeout(const Duration(seconds: 10));
      if (type == OtpType.recovery) recoverySessionActive = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// A5: set the new password on the live recovery session.
  Future<UserResponse> updatePassword(String newPassword) async {
    final res = await _client.auth
        .updateUser(UserAttributes(password: newPassword));
    recoverySessionActive = false;
    return res;
  }

  /// A5: sign out every session except this device after a reset.
  Future<void> signOutOtherSessions() =>
      _client.auth.signOut(scope: SignOutScope.others);

  /// Google / Facebook sign-in. Opens the system browser, never a web view.
  Future<void> signInWithProvider(OAuthProvider provider) =>
      _client.auth.signInWithOAuth(
        provider,
        redirectTo: oauthRedirectTo,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );

  /// بياناتي: request an OTP on a NEW phone number. The number is only
  /// saved after [confirmPhoneChange] verifies the code.
  Future<void> requestPhoneChange(String phone) =>
      _client.auth.updateUser(UserAttributes(phone: phone));

  /// بياناتي: verify the phone-change OTP.
  Future<void> confirmPhoneChange(String phone, String token) =>
      _client.auth.verifyOTP(
        type: OtpType.phoneChange,
        phone: phone,
        token: token,
      );

  /// الخروج بيقفل الدور اللي المالك بيمثّله كمان: الدور ده حالة شغل مش
  /// هوية، ومايصحّش يفضل مفتوح لحد الدخول اللي بعده.
  Future<void> signOut() async {
    try {
      await _client
          .rpc<dynamic>('staff_set_acting_role', params: {'p_role': null})
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // مش موظف أو الشبكة واقعة: الخروج بيكمّل برضه.
    }
    await _client.auth.signOut();
  }

  /// Returns the caller's profile row, or null when it does not exist yet.
  Future<Map<String, dynamic>?> fetchProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;
    final row = await _client
        .from('profiles')
        .select(
            'id, kind, full_name, phone, area, email, birth_date, language, notification_prefs')
        .eq('id', userId)
        .maybeSingle().timeout(const Duration(seconds: 10));
    return row;
  }

  /// بياناتي page: name, email, birth date. Phone changes go through the
  /// OTP flow, never a plain update.
  Future<void> saveAccountDetails({
    required String fullName,
    String? email,
    String? birthDateIso,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client.from('profiles').update({
      'full_name': fullName,
      'email': email,
      'birth_date': birthDateIso,
    }).eq('id', userId);
  }

  /// Persists language + notification switches on the profile row.
  Future<void> savePreferences({
    String? language,
    Map<String, bool>? notificationPrefs,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client.from('profiles').update({
      if (language != null) 'language': language,
      if (notificationPrefs != null) 'notification_prefs': notificationPrefs,
    }).eq('id', userId);
  }

  /// Saves the short post-signup profile (name + area, C2).
  Future<void> saveProfile({required String fullName, String? area}) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client
        .from('profiles')
        .update({'full_name': fullName, 'area': area})
        .eq('id', userId);
  }
}

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// معرّف المستخدم اللي داخل دلوقتي، أو null لو مفيش جلسة.
///
/// الشاشات بتقراه من هنا بدل ما تنادي `Supabase.instance` جوه build:
/// النداء المباشر بيكسر أي اختبار، و`currentUser!` بيرمي استثناء لو
/// الجلسة انتهت في نص شغل الموظف.
final currentUserIdProvider = Provider<String?>((ref) {
  ref.watch(authStateProvider);
  try {
    return ref.watch(supabaseClientProvider).auth.currentUser?.id;
  } catch (_) {
    return null;
  }
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

/// Emits on every auth change (sign in, sign out, token refresh).
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).authStates,
);

/// The signed-in user's profile. Null while loading or signed out.
final profileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).fetchProfile();
});

/// Auth feature flags (phone/email/google/facebook). Read through the
/// anon-safe get_auth_flags RPC; a missing key falls back to the spec
/// default so a half-migrated project does not break the front door.
class AuthFlags {
  const AuthFlags({
    this.phone = false,
    this.email = true,
    this.google = true,
    this.facebook = true,
  });
  final bool phone;
  final bool email;
  final bool google;
  final bool facebook;

  static const fallback = AuthFlags();

  factory AuthFlags.fromJson(Map<String, dynamic>? json) {
    if (json == null) return fallback;
    bool b(String k, bool d) => json[k] is bool ? json[k] as bool : d;
    return AuthFlags(
      phone: b('phone_auth_enabled', false),
      email: b('email_auth_enabled', true),
      google: b('google_auth_enabled', true),
      facebook: b('facebook_auth_enabled', true),
    );
  }
}

final authFlagsProvider = FutureProvider<AuthFlags>((ref) async {
  try {
    final res = await ref
        .watch(supabaseClientProvider)
        .rpc<dynamic>('get_auth_flags');
    return AuthFlags.fromJson(Map<String, dynamic>.from(res as Map));
  } catch (_) {
    return AuthFlags.fallback;
  }
});

/// نطاق إيميلات الموظفين اللي بتتحسب من اسم المستخدم.
const String staffEmailDomain = 'staff.omran.app';

/// مدخل الدخول → الإيميل: اللي فيه `@` إيميل حقيقي، وغيره اسم مستخدم.
/// فاضي لو المدخل فاضي.
String staffEmailFor(String identifier) {
  final v = identifier.trim().toLowerCase();
  if (v.isEmpty) return '';
  if (v.contains('@')) return v;
  return '$v@$staffEmailDomain';
}

/// محاولة دخول عدّت الحد (`staff_login_guard`).
bool staffLoginRateLimited(Object error) =>
    error is PostgrestException &&
    error.message.contains('too_many_attempts');

/// نص فشل الدخول اللي الموظف بيشوفه.
///
/// الاسم المش موجود، وكلمة السر الغلط، والحساب الموقوف كلهم بيرجعوا نفس
/// النص: أي فرق بينهم بيقول للمهاجم مين له حساب. الشبكة والسيرفر ليهم
/// نصهم لأنهم مش رد على بيانات الدخول أصلًا.
String staffLoginFailureText(Object error) {
  final text = error.toString();
  final network = text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('Failed host lookup') ||
      text.contains('Network is unreachable') ||
      text.contains('Retryable') ||
      error.runtimeType.toString().contains('Retryable') ||
      error is TimeoutException;
  if (network) {
    return error is TimeoutException
        ? 'السيرفر مش بيرد — جرّب بعد شوية'
        : 'مفيش اتصال بالإنترنت — اتأكد من الشبكة وجرّب تاني';
  }
  if (staffLoginRateLimited(error)) {
    return 'محاولات دخول كتير — استنى ربع ساعة وجرّب تاني';
  }
  if (error is AuthException) {
    // خطأ سيرفر مش رد على بيانات الدخول: نصه العام زي الأول.
    final code = int.tryParse(error.statusCode ?? '');
    final raw = error.message.toLowerCase();
    if ((code != null && code >= 500) ||
        raw.contains('unexpected') ||
        raw.contains('database')) {
      return 'حصل خطأ في الدخول — جرّب تاني';
    }
    return 'اسم المستخدم أو كلمة السر غلط';
  }
  return 'حصل خطأ غير متوقع — جرّب تاني';
}

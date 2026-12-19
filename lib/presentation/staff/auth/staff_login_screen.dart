import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../staff_scaffold.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_toast.dart';
import '../manager/manager_more_repository.dart';
import 'staff_session.dart';

/// M-03 login / M-04 customer-account error state.
/// Email + password only; no staff self-signup.
class StaffLoginScreen extends ConsumerStatefulWidget {
  const StaffLoginScreen({super.key});

  @override
  ConsumerState<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends ConsumerState<StaffLoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Set when sign-in succeeded but the gate says the account is a
  /// customer — renders the M-04 layout.
  bool _customerRejected = false;
  String _gateMessage = '';
  String _gateCode = '';
  bool _showPassword = false;

  /// ترجمة كود البوابة لرسالة مختصرة على التوست.
  static String _gateToastMessage(String code) {
    switch (code) {
      case 'no_member':
      case 'not_staff':
        return 'الحساب ده مش موظف في عمران — كلّم المدير';
      case 'inactive':
        return 'حسابك متوقف — كلّم المدير يفعّله';
      case 'no_role':
        return 'حسابك مالوش صلاحية — كلّم المدير';
      case 'customer':
        return 'الحساب ده حساب عميل — ادخل من تطبيق العملاء';
      default:
        return 'مش قادرين ندخّلك — جرّب تاني';
    }
  }

  static bool _isTimeout(Object e) =>
      e is TimeoutException || e.toString().contains('TimeoutException');

  static bool _isNetworkError(Object e) {
    final s = e.toString();
    return s.contains('SocketException') ||
        s.contains('ClientException') ||
        s.contains('Failed host lookup') ||
        s.contains('Network is unreachable');
  }

  /// «نسيت الرقم السري؟» — RPC بتسجّل الطلب من غير جلسة وبترجّع
  /// نفس الرد دايماً عشان محدش يعرف مين موظف ومين لأ.
  Future<void> _requestReset() async {
    final identifier = _identifier.text.trim();
    if (identifier.isEmpty) {
      staffToast(context, 'اكتب اسم المستخدم الأول',
          kind: StaffToastKind.error);
      return;
    }
    try {
      final email =
          await ref.read(authRepositoryProvider).staffLoginEmailFor(identifier);
      if (email != null) await requestPasswordResetByEmail(email);
      if (mounted) {
        staffToast(
          context,
          'وصل طلبك للمدير، وهو هيظبطلك رقم سري جديد',
          kind: StaffToastKind.ok,
        );
      }
    } catch (_) {
      if (mounted) {
        staffToast(context, 'مش قادرين نبعت الطلب، جرّب تاني',
            kind: StaffToastKind.error);
      }
    }
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      final email = await auth
          .staffLoginEmailFor(_identifier.text)
          .timeout(const Duration(seconds: 20));
      if (email == null) {
        // نفس الرسالة للاسم المش موجود وللحساب الموقوف: مفيش تفريق.
        if (mounted) {
          const msg = 'اسم المستخدم أو كلمة السر غلط';
          setState(() {
            _error = msg;
            _busy = false;
          });
          staffToast(context, msg, kind: StaffToastKind.error);
        }
        return;
      }
      await auth
          .signInWithEmail(email, _password.text)
          .timeout(const Duration(seconds: 20));
      // Gate check: the provider auto-rebuilds on the auth change, but
      // an invalidate mid-flight can orphan the .future — retry once,
      // then let the router//home gate decide instead of hanging.
      StaffSession? session;
      try {
        session = await ref
            .read(staffSessionProvider.future)
            .timeout(const Duration(seconds: 20));
      } on TimeoutException {
        ref.invalidate(staffSessionProvider);
        session = await ref
            .read(staffSessionProvider.future)
            .timeout(const Duration(seconds: 20));
      }
      if (!mounted) return;
      if (session == null) {
        final gate = await ref.read(staffGateProvider.future);
        if (!mounted) return;
        setState(() {
          _customerRejected = true;
          _gateMessage = gate.message;
          _gateCode = gate.code;
        });
        staffToast(
          context,
          _gateToastMessage(gate.code),
          kind: StaffToastKind.error,
        );
        await ref.read(authRepositoryProvider).signOut();
      } else {
        // Explicit navigation — don't rely on redirect timing.
        context.go('/home');
      }
    } on TimeoutException {
      if (mounted) {
        const msg = 'السيرفر مش بيرد — جرّب بعد شوية';
        setState(() => _error = msg);
        staffToast(context, msg, kind: StaffToastKind.error);
      }
    } on AuthException catch (e) {
      // AuthRetryableFetchException = مشكلة شبكة/سيرفر مش رد — مش بيانات غلط.
      final network = _isNetworkError(e) ||
          e.runtimeType.toString().contains('Retryable');
      final raw = e.message.toLowerCase();
      final msg = network
          ? (_isTimeout(e)
              ? 'السيرفر مش بيرد — جرّب بعد شوية'
              : 'مفيش اتصال بالإنترنت — اتأكد من الشبكة وجرّب تاني')
          : raw.contains('invalid login') || raw.contains('invalid_credentials')
              ? 'اسم المستخدم أو كلمة السر غلط'
              : raw.contains('email not confirmed')
                  ? 'الإيميل مش متأكد — كلّم المدير'
                  : 'حصل خطأ في الدخول — جرّب تاني';
      if (mounted) {
        setState(() => _error = msg);
        staffToast(context, msg, kind: StaffToastKind.error);
      }
    } catch (e) {
      final msg = _isNetworkError(e)
          ? 'مفيش اتصال بالإنترنت — اتأكد من الشبكة وجرّب تاني'
          : 'حصل خطأ غير متوقع — جرّب تاني';
      if (mounted) {
        setState(() => _error = msg);
        staffToast(context, msg, kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(
        title: _customerRejected ? 'تسجيل الدخول' : 'تسجيل الدخول',
        onClose: () {},
      ),
      body: StaffBody(
        children: [ Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_customerRejected) ...[
              const SizedBox(height: 8),
              Text(
                'ع عمران · تطبيق الموظفين\nادخل باسم المستخدم اللي المدير ادّاه لك',
                style: StaffText.of(context).cardBody.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: 24),
              StaffAuthCard(
                children: [
                  StaffAuthField(
                    label: 'اسم المستخدم',
                    controller: _identifier,
                  ),
                  const SizedBox(height: 12),
                  StaffAuthField(
                    label: 'كلمة المرور',
                    controller: _password,
                    obscure: !_showPassword,
                    suffix: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: AppColors.staffLabel,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    StaffNote(text: _error!),
                  ],
                  const SizedBox(height: 16),
                  StaffButton(
                    label: 'دخول',
                    onPressed: _busy ? null : _submit,
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: StaffButton(
                      label: 'نسيت الرقم السري؟',
                      kind: StaffButtonKind.tertiary,
                      onPressed: _busy ? null : _requestReset,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'الإصدار ٢٫١ · بناء ٢١٤',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(11),
                    color: AppColors.staffLabel,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ] else ...[
              const SizedBox(height: 8),
              StaffAuthCard(
                children: [
                  StaffNote(
                    text: _gateMessage.isEmpty
                        ? 'مش قادرين ندخّلك'
                        : _gateMessage,
                  ),
                  if (_gateCode.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'كود: $_gateCode',
                        style: TextStyle(
                          fontSize: context.sizes.f(10),
                          color: AppColors.staffLabel,
                        ),
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    StaffNote(text: _error!),
                  ],
                  const SizedBox(height: 16),
                  StaffAuthField(
                    label: 'اسم المستخدم',
                    controller: _identifier,
                  ),
                  const SizedBox(height: 12),
                  StaffAuthField(
                    label: 'كلمة المرور',
                    controller: _password,
                    obscure: !_showPassword,
                    suffix: IconButton(
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: AppColors.staffLabel,
                      ),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaffButton(
                    label: 'دخول',
                    onPressed: _busy ? null : _submit,
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: StaffButton(
                      label: 'نسيت الرقم السري؟',
                      kind: StaffButtonKind.tertiary,
                      onPressed: _busy ? null : _requestReset,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: StaffButton(
                      label: 'كلّم الدعم',
                      kind: StaffButtonKind.secondary,
                      onPressed: () => staffToast(
                        context,
                        'كلّم إدارة الورشة — الدعم المباشر لسه بيتفعل',
                        kind: StaffToastKind.info,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  StaffButton(
                    label: 'جرّب حساب تاني',
                    kind: StaffButtonKind.tertiary,
                    onPressed: () => setState(() {
                      _customerRejected = false;
                      _gateMessage = '';
                      _gateCode = '';
                      _error = null;
                      _password.clear();
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'لو عندك حساب عميل بنفس البريد، كلّم المدير يظبطلك الحساب.',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: context.sizes.f(11.5),
                    color: AppColors.staffLabel,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        )],
      ),
    );
  }
}

class StaffAuthCard extends StatelessWidget {
  const StaffAuthCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class StaffAuthField extends StatelessWidget {
  const StaffAuthField({
    super.key,
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
  });
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: StaffText.of(context).sheetKey),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          style: StaffText.of(context).cardBody,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.staffQuiet,
            suffixIcon: suffix,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.staffInputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.staffInputBorder),
            ),
          ),
        ),
      ],
    );
  }
}

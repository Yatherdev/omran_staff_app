import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/boot_log.dart';
import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/staff_type.dart';
import '../staff_scaffold.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_toast.dart';
import 'staff_session.dart';

/// M-03 login / M-04 customer-account error state.
/// Email + password only; no staff self-signup.
class StaffLoginScreen extends ConsumerStatefulWidget {
  const StaffLoginScreen({super.key});

  @override
  ConsumerState<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends ConsumerState<StaffLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Set when sign-in succeeded but the gate says the account is a
  /// customer — renders the M-04 layout.
  bool _customerRejected = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      debugPrint('LOGIN: signIn start');
      bootLog('login: signIn start');
      await ref
          .read(authRepositoryProvider)
          .signInWithEmail(_email.text.trim(), _password.text)
          .timeout(const Duration(seconds: 20));
      debugPrint('LOGIN: signIn ok — checking staff gate');
      bootLog('login: signIn ok');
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
      debugPrint('LOGIN: gate result=${session != null}');
      bootLog('login: gate result=${session != null}');
      if (!mounted) return;
      if (session == null) {
        setState(() => _customerRejected = true);
        await ref.read(authRepositoryProvider).signOut();
      } else {
        // Explicit navigation — don't rely on redirect timing.
        context.go('/home');
      }
    } on TimeoutException {
      debugPrint('LOGIN: timeout');
      bootLog('login: timeout');
      if (mounted) {
        setState(() => _error = 'السيرفر مش بيرد — اتأكد من النت وحاول تاني');
      }
    } on AuthException catch (e) {
      debugPrint('LOGIN: auth error ${e.message}');
      bootLog('login: auth error ${e.message}');
      setState(() => _error = e.message);
    } catch (e) {
      debugPrint('LOGIN: unexpected $e');
      bootLog('login: unexpected $e');
      setState(() => _error = 'حصل خطأ، جرّب تاني');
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
                'ع عمران · تطبيق الموظفين\nادخل ببريدك الوظيفي',
                style: StaffText.cardBody.copyWith(color: AppColors.heading),
              ),
              const SizedBox(height: 24),
              StaffAuthCard(
                children: [
                  StaffAuthField(
                    label: 'البريد الوظيفي',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  StaffAuthField(
                    label: 'كلمة المرور',
                    controller: _password,
                    obscure: true,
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
                ],
              ),
              const SizedBox(height: 24),
              const Center(
                child: Text(
                  'الإصدار ٢٫١ · بناء ٢١٤',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 11,
                    color: AppColors.staffLabel,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ] else ...[
              const SizedBox(height: 8),
              StaffAuthCard(
                children: [
                  const StaffNote(
                    text:
                        'البريد ده مسجّل كحساب عميل — تطبيق الموظفين للموظفين بس، والعميل بيدخل من تطبيق العملاء.',
                  ),
                  const SizedBox(height: 16),
                  StaffAuthField(
                    label: 'البريد الوظيفي',
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  StaffButton(
                    label: 'دخول',
                    onPressed: _busy ? null : _submit,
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
                ],
              ),
              const SizedBox(height: 24),
              const Center(
                child: Text(
                  'لو عندك حساب عميل بنفس البريد، كلّم المدير يظبطلك الحساب.',
                  style: TextStyle(
                    fontFamily: 'IBMPlexSansArabic',
                    fontSize: 11.5,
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
  });
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: StaffText.sheetKey),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          style: StaffText.cardBody,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.staffQuiet,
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

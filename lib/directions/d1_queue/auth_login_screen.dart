// اتجاه ١ — تسجيل الدخول: خطوة واحدة واضحة، والغلط بيقول سببه.
//
// نفس مسار الشاشة القديمة: اسم المستخدم → إيميل (staffLoginEmailFor) →
// signInWithEmail → بوابة الجلسة. مفيش تسجيل جديد من هنا.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme.dart';
import '../../../data/auth_repository.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1LoginScreen extends ConsumerStatefulWidget {
  const D1LoginScreen({super.key});

  @override
  ConsumerState<D1LoginScreen> createState() => _D1LoginScreenState();
}

class _D1LoginScreenState extends ConsumerState<D1LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _ready =>
      _identifier.text.trim().isNotEmpty && _password.text.isNotEmpty;

  static String _gateMessage(String code) => switch (code) {
        'no_member' || 'not_staff' => 'الحساب ده مش موظف في عمران — كلّم المدير',
        'inactive' => 'حسابك متوقف — كلّم المدير يفعّله',
        'no_role' => 'حسابك مالوش صلاحية — كلّم المدير',
        'customer' => 'الحساب ده حساب عميل — ادخل من تطبيق العملاء',
        _ => 'مش قادرين ندخّلك — جرّب تاني',
      };

  static String _authMessage(Object e) {
    final raw = e.toString().toLowerCase();
    if (raw.contains('socket') ||
        raw.contains('clientexception') ||
        raw.contains('failed host lookup')) {
      return 'مفيش اتصال بالإنترنت — اتأكد من الشبكة وجرّب تاني';
    }
    if (raw.contains('invalid login') || raw.contains('invalid_credentials')) {
      return 'اسم المستخدم أو كلمة السر غلط';
    }
    return 'حصل خطأ في الدخول — جرّب تاني';
  }

  Future<void> _submit() async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = ref.read(authRepositoryProvider);
      final email =
          await auth.staffLoginEmailFor(_identifier.text.trim());
      if (email == null) {
        // نفس الرسالة للاسم المش موجود وللحساب الموقوف.
        if (!mounted) return;
        const msg = 'اسم المستخدم أو كلمة السر غلط';
        setState(() => _error = msg);
        staffToast(context, msg, kind: StaffToastKind.error);
        return;
      }
      await auth.signInWithEmail(email, _password.text);

      final session = await ref.read(staffSessionProvider.future);
      if (!mounted) return;
      if (session == null) {
        final gate = await ref.read(staffGateProvider.future);
        if (!mounted) return;
        final msg = _gateMessage(gate.code);
        setState(() => _error = msg);
        staffToast(context, msg, kind: StaffToastKind.error);
        await ref.read(authRepositoryProvider).signOut();
        return;
      }
      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      final msg = _authMessage(e);
      setState(() => _error = msg);
      staffToast(context, msg, kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'دخول الموظفين'),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(D1.gutter),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('اسم المستخدم والباسورد',
                          style: StaffText.of(context)
                              .s(15, FontWeight.w700, AppColors.heading)),
                      const SizedBox(height: 6),
                      Text('الحساب بيتعمل من المدير — مفيش تسجيل جديد من هنا.',
                          style: StaffText.of(context)
                              .s(12, FontWeight.w400, AppColors.staffQuietText)),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _identifier,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'اسم المستخدم',
                          hintText: 'زي ما المدير عمله لك',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _password,
                        obscureText: !_show,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'كلمة السر',
                          suffixIcon: IconButton(
                            icon: Icon(
                              _show
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            onPressed: () => setState(() => _show = !_show),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!,
                            style: StaffText.of(context).s(12,
                                FontWeight.w400, AppColors.staffBadText)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
                SizedBox(
                  width: double.infinity,
                  child: StaffButton(
                    // مقفول لحد ما الاتنين يتكتبوا — مفيش دخول بمسودة ناقصة.
                    label: _busy ? 'بيدخل…' : 'دخول',
                    onPressed: _ready && !_busy ? _submit : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

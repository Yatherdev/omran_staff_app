// اتجاه ١ — موظف جديد: الاسم واسم المستخدم والدور، والباقي بيتولّد.
//
// الحساب بيتعمل بـ`admin_create_staff` (owner-only، migration 20261208000027).
// من غير إيميل: بيتولّد من اسم المستخدم بـ`staffEmailFor` — نفس قاعدة الدخول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../../data/auth_repository.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/manager/manager_staff_account_screens.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerCreateStaffScreen extends ConsumerStatefulWidget {
  const D1ManagerCreateStaffScreen({super.key});

  @override
  ConsumerState<D1ManagerCreateStaffScreen> createState() =>
      _D1ManagerCreateStaffScreenState();
}

class _D1ManagerCreateStaffScreenState
    extends ConsumerState<D1ManagerCreateStaffScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  String _role = 'expert';
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  String get _user => _username.text.trim().toLowerCase();

  bool get _nameOk => _name.text.trim().isNotEmpty;
  bool get _userOk => staffUsernameValid(_user);
  bool get _passOk => _password.text.length >= 8;
  bool get _canSubmit => _nameOk && _userOk && _passOk && !_busy;

  /// سبب قفل الزرار — بيتكتب، مفيش قفل صامت.
  String? get _blockReason {
    if (!_nameOk) return 'اكتب اسم الموظف.';
    if (_user.isEmpty) return 'اكتب اسم المستخدم اللي هيدخل بيه.';
    if (!_userOk) {
      return 'اسم المستخدم: حروف إنجليزي وأرقام و . _ - من ٣ لـ٣٢ حرف.';
    }
    if (!_passOk) return 'كلمة السر ٨ أحرف على الأقل.';
    return null;
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      await adminCreateStaff(
        // الإيميل مش حقل في الشاشة: بيتولّد من اسم المستخدم زي شاشة الدخول.
        email: staffEmailFor(_user),
        username: _user,
        password: _password.text,
        fullName: _name.text.trim(),
        role: _role,
        employeeCode: _code.text.trim().isEmpty ? null : _code.text.trim(),
      );
      ref.invalidate(managerStaffProvider);
      if (!mounted) return;
      staffToastOk(context, 'اتعمل حساب ${staffRoleAr(_role)}');
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return D1Scaffold(
      appBar: const StaffAppBar(
          title: 'موظف جديد', subtitle: 'الحساب والدور'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
        children: [
          D1Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field('الاسم بالكامل', _name, onChanged: () => setState(() {})),
                const SizedBox(height: 10),
                _field('اسم المستخدم · اللي بيدخل بيه', _username,
                    ltr: true, onChanged: () => setState(() {})),
                const SizedBox(height: 4),
                Text(
                  _user.isEmpty
                      ? 'الإيميل بيتولّد من اسم المستخدم.'
                      : 'الإيميل: ${staffEmailFor(_user)}',
                  style: t.s(11, FontWeight.w400, AppColors.staffLabel),
                  textDirection: _user.isEmpty ? null : TextDirection.ltr,
                  textAlign: _user.isEmpty ? null : TextAlign.right,
                ),
                const SizedBox(height: 10),
                _field('كلمة السر · ٨ أحرف على الأقل', _password,
                    obscure: _obscure,
                    onChanged: () => setState(() {}),
                    suffix: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )),
                const SizedBox(height: 10),
                _field('كود الموظف · اختياري', _code, ltr: true),
              ],
            ),
          ),
          const SizedBox(height: D1.gap),
          const D1SectionTitle(title: 'الدور', hint: 'بيحدد شاشات التطبيق'),
          D1Card(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in kStaffRoleKeys)
                  _RoleChip(
                    label: staffRoleAr(r),
                    selected: r == _role,
                    onTap: () => setState(() => _role = r),
                  ),
              ],
            ),
          ),
          const SizedBox(height: D1.gap),
          if (_blockReason != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_blockReason!,
                  style: t.s(12, FontWeight.w400, AppColors.staffBadText)),
            ),
          D1RunButton(
            label: 'اعمل الحساب',
            filled: _canSubmit,
            done: 'اتعمل',
            run: _create,
          ),
          const SizedBox(height: 8),
          Text(
            'إنشاء الحسابات من صلاحيات المالك — القاعدة بترفض غير كده.',
            style: t.s(11, FontWeight.w400, AppColors.staffLabel),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _field(
    String hint,
    TextEditingController controller, {
    bool obscure = false,
    bool ltr = false,
    Widget? suffix,
    VoidCallback? onChanged,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      textDirection: ltr ? TextDirection.ltr : null,
      onChanged: onChanged == null ? null : (_) => onChanged(),
      decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(D1.radius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.staffQuiet,
          borderRadius: BorderRadius.circular(D1.radius),
        ),
        child: Text(
          label,
          style: t.s(12.5, FontWeight.w600,
              selected ? Colors.white : AppColors.heading),
        ),
      ),
    );
  }
}

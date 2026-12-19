import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_labels.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'manager_more_repository.dart';
import 'manager_repository.dart';

// M-52 حساب موظف جديد — edge function create-staff (owner only)
// ---------------------------------------------------------------------------

class ManagerCreateStaffScreen extends ConsumerStatefulWidget {
  const ManagerCreateStaffScreen({super.key});

  @override
  ConsumerState<ManagerCreateStaffScreen> createState() =>
      _ManagerCreateStaffScreenState();
}

class _ManagerCreateStaffScreenState
    extends ConsumerState<ManagerCreateStaffScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  String _role = 'expert';
  bool _busy = false;
  bool _obscure = true;

  static const _roles = [
    ('expert', 'خبير'),
    ('customer_service', 'خدمة عملاء'),
    ('management', 'إدارة'),
    ('carpenter', 'نجار'),
    ('workshop_worker', 'عامل ورشة'),
    ('resources', 'موارد'),
    ('owner', 'مالك'),
  ];

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final username = _username.text.trim().toLowerCase();
    if (_name.text.trim().isEmpty ||
        username.isEmpty ||
        _password.text.length < 8) {
      staffToast(context, 'الاسم واسم المستخدم وكلمة سر (٨+) لازمين',
          kind: StaffToastKind.error);
      return;
    }
    if (!staffUsernameValid(username)) {
      staffToast(context, 'اسم المستخدم: حروف إنجليزي وأرقام و . _ - من ٣ لـ٣٢',
          kind: StaffToastKind.error);
      return;
    }
    setState(() => _busy = true);
    try {
      // admin_create_staff RPC (migration 20261208000027) — owner-only,
      // replaces the undeployed create-staff edge function.
      await adminCreateStaff(
            // من غير إيميل: الحساب بيدخل بإيميل الصيغة الثابتة من اسم المستخدم.
            email: _email.text.trim().isEmpty
                ? staffEmailFor(username)
                : _email.text.trim(),
            username: username,
            password: _password.text,
            fullName: _name.text.trim(),
            role: _role,
            employeeCode:
                _code.text.trim().isEmpty ? null : _code.text.trim(),
          );
      ref.invalidate(managerStaffProvider);
      if (mounted) {
        staffToastOk(context, 'اتعمل حساب الموظف');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) _staffAccountError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(
          title: 'حساب موظف جديد',
          subtitle: 'المالك بس',
          onClose: () => Navigator.of(context).maybePop()),
      body: StaffBody(children: [
        StaffCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('بيانات الحساب', style: StaffText.of(context).cardTitle),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                decoration: const InputDecoration(hintText: 'الاسم بالكامل'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _username,
                decoration: const InputDecoration(
                  hintText: 'اسم المستخدم · اللي بيدخل بيه',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'البريد الإلكتروني'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _password,
                obscureText: _obscure,
                decoration: InputDecoration(
                  hintText: 'كلمة السر · ٨ أحرف على الأقل',
                  suffixIcon: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _code,
                decoration:
                    const InputDecoration(hintText: 'كود الموظف (اختياري)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        StaffCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الدور', style: StaffText.of(context).cardTitle),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _roles)
                    StaffChip(
                      label: r.$2,
                      selected: _role == r.$1,
                      onTap: () => setState(() => _role = r.$1),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const StaffNote(
          text:
              'الحساب بيتعمل مؤكد على طول (مش محتاج تفعيل) · الموظف بيسجل دخول باسم المستخدم وكلمة السر.',
        ),
        const SizedBox(height: 16),
        StaffButtonRow(children: [
          Expanded(
            child: StaffButton(
              label: 'اعمل الحساب',
              onPressed: _busy ? null : _create,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: StaffButton(
              label: 'إلغاء',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ]),
      ]),
    );
  }

}

// ---------------------------------------------------------------------------
// M-53 موظف · تفاصيل + إيقاف/تفعيل
// ---------------------------------------------------------------------------

class ManagerStaffDetailScreen extends ConsumerStatefulWidget {
  const ManagerStaffDetailScreen({super.key, required this.profileId});
  final String profileId;

  @override
  ConsumerState<ManagerStaffDetailScreen> createState() =>
      _ManagerStaffDetailScreenState();
}

class _ManagerStaffDetailScreenState
    extends ConsumerState<ManagerStaffDetailScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final Set<String> _roles = {};
  List<String> _originalRoles = const [];
  bool _busy = false;
  bool _saving = false;
  bool _loaded = false;
  bool _editing = false;
  bool _obscure = true;

  static const _allRoles = [
    ('owner', 'مالك'),
    ('management', 'إدارة'),
    ('expert', 'خبير'),
    ('customer_service', 'خدمة عملاء'),
    ('carpenter', 'نجار'),
    ('workshop_worker', 'عامل ورشة'),
    ('resources', 'موارد'),
  ];

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _load(Map<String, dynamic> m) {
    if (_loaded) return;
    _loaded = true;
    _name.text = m['name']?.toString() ?? '';
    _username.text = m['username']?.toString() ?? '';
    _email.text = m['email']?.toString() ?? '';
    _phone.text = m['phone']?.toString() ?? '';
    _code.text = m['employee_code']?.toString() ?? '';
    _originalRoles = [
      for (final r in (m['roles'] as List? ?? const [])) r.toString()
    ];
    _roles.addAll(_originalRoles);
  }

  Future<void> _toggle(bool active) async {
    setState(() => _busy = true);
    try {
      await staffSetMemberActive(widget.profileId, !active);
      ref.invalidate(managerStaffProvider);
    } catch (e) {
      if (mounted) staffToastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      staffToast(context, 'الاسم لازم', kind: StaffToastKind.error);
      return;
    }
    if (_roles.isEmpty) {
      staffToast(context, 'لازم دور واحد على الأقل',
          kind: StaffToastKind.error);
      return;
    }
    final pass = _password.text;
    if (pass.isNotEmpty && pass.length < 8) {
      staffToast(context, 'كلمة السر ٨ أحرف على الأقل',
          kind: StaffToastKind.error);
      return;
    }
    // Only send roles when they actually changed.
    final rolesChanged =
        _roles.length != _originalRoles.length ||
            !_roles.containsAll(_originalRoles);
    setState(() => _saving = true);
    try {
      final username = _username.text.trim().toLowerCase();
      if (username.isNotEmpty && !staffUsernameValid(username)) {
        staffToast(context, 'اسم المستخدم: حروف إنجليزي وأرقام و . _ - من ٣ لـ٣٢',
            kind: StaffToastKind.error);
        setState(() => _saving = false);
        return;
      }
      await adminUpdateStaff(
            profileId: widget.profileId,
            fullName: _name.text.trim(),
            // فاضي = سيب الاسم زي ما هو؛ القاعدة بتفهم '' على إنه شيل الاسم.
            username: staffUsernamePayload(_username.text),
            email: _email.text.trim().isEmpty
                ? null
                : _email.text.trim(),
            password: pass.isEmpty ? null : pass,
            employeeCode: _code.text,
            phone: _phone.text.trim(),
            roles: rolesChanged ? _roles.toList() : null,
          );
      ref.invalidate(managerStaffProvider);
      _password.clear();
      if (mounted) {
        staffToastOk(context, 'اتحفظت التعديلات');
        setState(() => _editing = false);
      }
    } catch (e) {
      if (mounted) _staffAccountError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final staff = ref.watch(managerStaffProvider);
    final list0 = staff.valueOrNull ?? const <Map<String, dynamic>>[];
    final m0 = list0.firstWhere(
      (x) => x['profile_id'] == widget.profileId,
      orElse: () => const <String, dynamic>{},
    );
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: staff,
      title: m0['name']?.toString() ?? '—',
      subtitle: m0['is_active'] == true ? 'نشط' : 'موقوف',
      loadingRows: 3,
      onRetry: () => ref.invalidate(managerStaffProvider),
      children: (list) {
        final m = list.firstWhere(
          (x) => x['profile_id'] == widget.profileId,
          orElse: () => const <String, dynamic>{},
        );
        if (m.isEmpty) {
          return const [StaffEmptyState(title: 'مش موجود')];
        }
        _load(m);
        final active = m['is_active'] == true;

        // ---- View mode: read-only card + edit / activate buttons ----
        if (!_editing) {
          return [
            _ResetRequestBlock(profileId: widget.profileId),
            StaffKeyValueCard(
              title: 'الموظف',
              rows: [
                StaffKeyValue(
                    label: 'الاسم', value: m['name']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'اسم المستخدم',
                    value: m['username']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'البريد',
                    value: m['email']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'الموبايل',
                    value: m['phone']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'كود الموظف',
                    value: m['employee_code']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'الأدوار',
                    value: (m['roles'] as List)
                        .map((r) => staffRoleAr(r.toString()))
                        .join(' · ')),
                StaffKeyValue(
                    label: 'الحالة', value: active ? 'نشط' : 'موقوف'),
                StaffKeyValue(
                    label: 'اتضاف',
                    value: formatDateArOr(m['created_at']?.toString())),
              ],
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'الإيقاف بيمنع الدخول فورًا — الحساب بيفضل موجود وكل شغله محفوظ.',
            ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'تعديل',
              kind: StaffButtonKind.secondary,
              onPressed: () => setState(() => _editing = true),
            ),
            const SizedBox(height: 8),
            StaffButton(
              label: active ? 'وقّف الحساب' : 'فعّل الحساب',
              kind: active
                  ? StaffButtonKind.destructive
                  : StaffButtonKind.primary,
              onPressed: _busy ? null : () => _toggle(active),
            ),
          ];
        }

        // ---- Edit mode: full form ----
        return [
            _ResetRequestBlock(profileId: widget.profileId),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('بيانات الموظف', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    decoration:
                        const InputDecoration(hintText: 'الاسم بالكامل'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _username,
                    decoration: const InputDecoration(
                      hintText: 'اسم المستخدم · سيبها فاضية لو مش عايز تغيّرها',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                        hintText: 'البريد الإلكتروني'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(hintText: 'رقم الموبايل'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _code,
                    decoration: const InputDecoration(
                        hintText: 'كود الموظف'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      hintText: 'كلمة سر جديدة · سيبها فاضية لو مش هتغير',
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الأدوار', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in _allRoles)
                        StaffChip(
                          label: r.$2,
                          selected: _roles.contains(r.$1),
                          onTap: () => setState(() {
                            if (_roles.contains(r.$1)) {
                              _roles.remove(r.$1);
                            } else {
                              _roles.add(r.$1);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'تغيير البريد أو كلمة السر بيسري على طول — الموظف يدخل بالجديد من أول محاولة.',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: _saving ? 'بيحفظ...' : 'احفظ التعديلات',
                  onPressed: _saving ? null : _save,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'إلغاء',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => setState(() => _editing = false),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            StaffButton(
              label: active ? 'وقّف الحساب' : 'فعّل الحساب',
              kind: active
                  ? StaffButtonKind.destructive
                  : StaffButtonKind.primary,
              onPressed: _busy ? null : () => _toggle(active),
            ),
        ];
      },
    );
  }
}

// ---------------------------------------------------------------------------
// طلب إعادة تعيين الرقم السري — بلوك بيظهر بس لما يكون فيه طلب مفتوح.
// الرقم السري مش بيتقرا ولا بيتعرض: المدير بيعيّن واحد جديد وبيقفل الطلب.
// ---------------------------------------------------------------------------

class _ResetRequestBlock extends ConsumerWidget {
  const _ResetRequestBlock({required this.profileId});
  final String profileId;

  Future<void> _assignNew(
      BuildContext context, WidgetRef ref, String requestId) async {
    final pass = TextEditingController();
    var obscure = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('عيّن رقم سري جديد'),
          content: TextField(
            controller: pass,
            obscureText: obscure,
            decoration: InputDecoration(
              hintText: 'الرقم السري الجديد · ٨ أحرف على الأقل',
              suffixIcon: IconButton(
                icon: Icon(obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setD(() => obscure = !obscure),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (pass.text.length < 8) {
                  staffToast(ctx, 'الرقم السري لازم ٨ حروف على الأقل',
                      kind: StaffToastKind.error);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await resolvePasswordReset(
            requestId: requestId,
            newPassword: pass.text,
          );
      ref.invalidate(openResetRequestsProvider);
      if (context.mounted) {
        staffToast(context, 'اتعيّن رقم سري جديد، والطلب اتقفل',
            kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (context.mounted) staffToastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resets = ref.watch(openResetRequestsProvider);
    final rows = resets.valueOrNull ?? const <Map<String, dynamic>>[];
    Map<String, dynamic>? request;
    for (final r in rows) {
      if (r['profile_id']?.toString() == profileId) {
        request = r;
        break;
      }
    }
    if (request == null) return const SizedBox.shrink();
    final requestId = request['id'].toString();
    final createdAt = request['created_at']?.toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StaffCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('إعادة تعيين الرقم السري', style: StaffText.of(context).cardTitle),
            const SizedBox(height: 6),
            Text(
              'الموظف طلب إعادة تعيين الرقم السري'
              '${createdAt != null ? ' · ${formatDateAr(createdAt)}' : ''}',
              style: StaffText.of(context).cardBody,
            ),
            const SizedBox(height: 10),
            StaffButton(
              label: 'عيّن رقم سري جديد',
              kind: StaffButtonKind.secondary,
              onPressed: () => _assignNew(context, ref, requestId),
            ),
          ],
        ),
      ),
    );
  }
}

/// اللي بيتبعت للدالة في تعديل الموظف: فاضي = `null` (سيب الاسم زي ما هو)،
/// لأن `''` معناها في القاعدة «شيل الاسم».
String? staffUsernamePayload(String raw) {
  final v = raw.trim().toLowerCase();
  return v.isEmpty ? null : v;
}

/// اسم المستخدم: حروف إنجليزي وأرقام و . _ - من ٣ لـ٣٢ — نفس قيد القاعدة.
bool staffUsernameValid(String v) =>
    RegExp(r'^[a-z0-9._-]{3,32}$').hasMatch(v.trim().toLowerCase());

/// أخطاء حساب الموظف: التكرار والصيغة ليهم كلام أوضح من الرسالة العامة.
void _staffAccountError(BuildContext context, Object e) {
  if (e.runtimeType.toString() == 'PostgrestException') {
    final dyn = e as dynamic;
    final code = (dyn.code ?? '').toString();
    final msg = (dyn.message ?? '').toString().toLowerCase();
    if (code == '23505' || (msg.contains('username') && msg.contains('exist'))) {
      staffToast(context, 'اسم المستخدم أو البريد محجوز — جرّب غيره',
          kind: StaffToastKind.error);
      return;
    }
    if (code == '22023') {
      staffToast(context, 'اسم المستخدم: حروف إنجليزي وأرقام و . _ - من ٣ لـ٣٢',
          kind: StaffToastKind.error);
      return;
    }
  }
  staffToastError(context, e);
}

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';

/// Staff session gate (spec: ACCESS, ROLES, IDENTITY).
///
/// Rule: `my_app_kind()` must return 'staff' AND a `staff_members` row
/// with `is_active` must exist for the signed-in user. Anything else is
/// a customer and never reaches a staff screen. `is_staff()` alone is
/// not enough.
///
/// Roles → app area:
///   owner, management            → manager
///   expert, customer_service     → employee
///   carpenter, workshop_worker   → production
///   resources                    → resources
class StaffSession {
  const StaffSession({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.employeeCode,
    required this.roles,
    required this.area,
    this.phone = '',
    this.permissions = const <String>{},
    this.permissionsLoaded = true,
  });

  final String userId;
  final String fullName;
  final String email;
  final String employeeCode;
  final List<String> roles;
  final String phone;

  /// One of: manager, employee, production, resources.
  final String area;

  /// مفاتيح `role_permissions` بتاعة الموظف، من `staff_my_permissions()`
  /// وقت الدخول. فاضية + `permissionsLoaded = false` يعني القراءة فشلت،
  /// وساعتها الحراسة بترجع لمنطقة الموظف بس (مفيش شاشة بتفضل فاضية).
  final Set<String> permissions;
  final bool permissionsLoaded;

  /// الحرس التفصيلي: منطقة الموظف بوابة أولى، وده المفتاح اللي بيحدد الفعل.
  /// الصلاحيات معروفة فعلاً: القراءة نجحت ورجعت مفاتيح.
  bool get permissionsKnown => permissionsLoaded && permissions.isNotEmpty;

  /// سبب مقفولية الأزرار — بيتعرض للمستخدم، مفيش سلوك صامت.
  String? get permissionsWarning {
    if (!permissionsLoaded) return 'مش قادرين نقرا صلاحياتك — جرّب تحدّث الصفحة';
    if (permissions.isEmpty) return 'صلاحيات دورك مش متظبطة — كلّم المدير';
    return null;
  }

  /// الأفعال الكتابية: مقفولة إلا لو المفتاح موجود فعلاً في المصفوفة.
  bool can(String permission) =>
      permissionsKnown && permissions.contains(permission);

  /// الشاشات للقراءة: بتفتح لو الصلاحيات مش معروفة، عشان مفيش شاشة تفضل فاضية.
  bool canRead(String permission) =>
      !permissionsKnown || permissions.contains(permission);

  bool hasRole(String role) => roles.contains(role);

  /// has_permission() RPC — the fixed permission keys only.
  Future<bool> hasPermission(String permission) async {
    try {
      final res = await Supabase.instance.client
          .rpc<dynamic>('has_permission', params: {'p_permission': permission});
      return res == true;
    } catch (_) {
      return false;
    }
  }
}

/// The four staff areas, in precedence order when a member holds
/// several roles.
const _areaByRole = {
  'owner': 'manager',
  'management': 'manager',
  'expert': 'employee',
  'customer_service': 'employee',
  'carpenter': 'production',
  'workshop_worker': 'production',
  'resources': 'resources',
};

const _areaPrecedence = ['manager', 'resources', 'production', 'employee'];

String _areaFor(List<String> roles) {
  for (final area in _areaPrecedence) {
    if (roles.any((r) => _areaByRole[r] == area)) return area;
  }
  // من غير دور معروف مفيش مساحة — الشاشة بتقول للموظف يكلّم المسؤول.
  return '';
}

/// نتيجة بوابة الموظف: إما session أو سبب واضح للرفض.
class StaffGateResult {
  const StaffGateResult.ok(this.session)
      : message = '',
        code = '';
  const StaffGateResult.failed(this.message, {this.code = ''}) : session = null;

  final StaffSession? session;
  final String message; // سطر عربي قصير يظهر للمستخدم
  final String code;    // كود قصير للتشخيص: not_staff / inactive / no_role / customer / error
}

/// Resolves the signed-in user's staff session, or null when the
/// account is not active staff. Re-evaluates on every auth change.
final staffGateProvider = FutureProvider<StaffGateResult>((ref) async {
  ref.watch(authStateProvider);
  final auth = ref.watch(authRepositoryProvider);
  final client = ref.watch(supabaseClientProvider);
  if (!auth.isSignedIn) {
    return const StaffGateResult.failed('مش مسجّل دخول', code: 'signed_out');
  }
  final userId = auth.currentUserId;
  if (userId == null) {
    return const StaffGateResult.failed('مش مسجّل دخول', code: 'signed_out');
  }

  // Gate 1: the app-kind RPC must say staff.
  String kind;
  try {
    final res = await client
        .rpc<dynamic>('my_app_kind')
        .timeout(const Duration(seconds: 15));
    kind = res is String ? res : (res?.toString() ?? '');
  } catch (_) {
    return StaffGateResult.failed('مش قادرين نسأل السيرفر عن نوع الحساب',
        code: 'server_error');
  }
  if (kind != 'staff') {
    return kind == 'customer'
        ? const StaffGateResult.failed('الحساب ده مسجّل كعميل، مش موظف',
            code: 'customer')
        : const StaffGateResult.failed('مفيش حساب موظف بالبيانات دي',
            code: 'not_staff');
  }

  // Gate 2: an ACTIVE staff_members row must exist.
  Map<String, dynamic>? member;
  try {
    member = await client
        .from('staff_members')
        .select('profile_id, employee_code')
        .eq('profile_id', userId)
        .eq('is_active', true)
        .maybeSingle()
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    return StaffGateResult.failed('مش قادرين نقرا بيانات الموظف',
        code: 'server_error');
  }
  if (member == null) {
    // نفرّق بين «مفيش صف» و«الصف موجود بس متوقف».
    Map<String, dynamic>? anyRow;
    try {
      anyRow = await client
          .from('staff_members')
          .select('is_active')
          .eq('profile_id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      anyRow = null;
    }
    return anyRow == null
        ? const StaffGateResult.failed('مفيش صف موظف للحساب ده في staff_members',
            code: 'no_member')
        : const StaffGateResult.failed('حساب الموظف متوقف (is_active = false)',
            code: 'inactive');
  }

  // Gate 3: roles.
  List<String> roles;
  try {
    final roleRows = await client
        .from('staff_roles')
        .select('role')
        .eq('staff_id', userId)
        .timeout(const Duration(seconds: 15));
    roles = [
      for (final r in roleRows as List)
        if (r is Map && r['role'] is String) r['role'] as String,
    ];
  } catch (_) {
    return StaffGateResult.failed('مش قادرين نقرا أدوار الموظف',
        code: 'server_error');
  }
  if (roles.isEmpty) {
    return const StaffGateResult.failed('الموظف موجود بس مالوش دور في staff_roles',
        code: 'no_role');
  }

  // Gate 4: profile (لو فاضي بنكمّل عادي).
  Map<String, dynamic>? profile;
  try {
    profile = await client
        .from('profiles')
        .select('full_name, email, phone')
        .eq('id', userId)
        .maybeSingle()
        .timeout(const Duration(seconds: 15));
  } catch (_) {
    profile = null;
  }

  // الصلاحيات: قراءة واحدة مع الجلسة. لو فشلت القراءة بنكمّل بمنطقة
  // الموظف زي الأول بدل ما نقفل الشاشات على حد.
  var permissions = const <String>{};
  var permissionsLoaded = true;
  try {
    final res = await client
        .rpc<dynamic>('staff_my_permissions')
        .timeout(const Duration(seconds: 15));
    permissions = {
      if (res is List)
        for (final p in res)
          if (p is String) p,
    };
  } catch (_) {
    permissionsLoaded = false;
    debugPrint('[staff] staff_my_permissions failed — read-only mode');
  }
  if (permissionsLoaded && permissions.isEmpty) {
    debugPrint('[staff] staff_my_permissions returned no keys for roles '
        '${roles.join(",")} — permission gate disabled');
  }

  return StaffGateResult.ok(StaffSession(
    userId: userId,
    permissions: permissions,
    permissionsLoaded: permissionsLoaded,
    fullName: (profile?['full_name'] as String?) ?? '',
    email: (profile?['email'] as String?) ??
        auth.client.auth.currentUser?.email ??
        '',
    employeeCode: (member['employee_code'] as String?) ?? '',
    roles: roles,
    area: _areaFor(roles),
    phone: (profile?['phone'] as String?) ?? '',
  ));
});

/// نفس النوع القديم بالظبط — كل الشاشات التانية ماتتلمسش.
final staffSessionProvider = FutureProvider<StaffSession?>((ref) async {
  final result = await ref.watch(staffGateProvider.future);
  return result.session;
});

/// الجلسة الحالية من غير انتظار (null قبل ما تحمّل). الشاشات بتستخدمها
/// للحرس التفصيلي: `staffSessionNow(ref)?.can('issue_quote') ?? false` للأفعال
/// الكتابية — null يعني مقفول — و`canRead` للشاشات.
StaffSession? staffSessionNow(WidgetRef ref) =>
    ref.watch(staffSessionProvider).valueOrNull;

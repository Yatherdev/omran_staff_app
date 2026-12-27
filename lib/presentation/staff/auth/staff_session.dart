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
///   expert                       → employee
///   carpenter                    → production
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
    this.actingRole,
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

  /// الدور اللي المالك شغّال بيه دلوقتي (من `staff_acting_role` في القاعدة).
  /// فاضي = دوره هو. بيتقرا مع الجلسة عشان التطبيق يفتح على الدور الصح
  /// حتى لو اتقفل واتفتح تاني — قبل كده القاعدة كانت فاكرة الدور
  /// والواجهة لأ.
  final String? actingRole;

  /// الحرس التفصيلي: منطقة الموظف بوابة أولى، وده المفتاح اللي بيحدد الفعل.
  /// الصلاحيات معروفة فعلاً: القراءة نجحت ورجعت مفاتيح.
  bool get permissionsKnown => permissionsLoaded && permissions.isNotEmpty;

  /// سبب مقفولية الأزرار — بيتعرض للمستخدم، مفيش سلوك صامت.
  String? get permissionsWarning {
    if (!permissionsLoaded) return 'مش قادرين نقرا صلاحياتك — جرّب تحدّث الصفحة';
    if (permissions.isEmpty) return 'صلاحيات دورك مش متظبطة — كلّم المدير';
    return null;
  }

  /// مفاتيح الأفعال: الكتابة والتحصيل والتسليم والإغلاق. دي اللي بتتقفل
  /// لما الصلاحيات تبقى غير معروفة. مفاتيح القراءة (`view_*`) مالهاش
  /// وجود هنا، عشان الشاشات ماتفضلش فاضية.
  static const actionKeys = <String>{
    'issue_quote',
    'edit_quote',
    'send_quote',
    'approve_discount',
    'issue_contract',
    'manage_contracts',
    'record_payment',
    'approve_payment_proof',
    'manage_warranty',
    'close_order',
    'review_order',
    'request_inspection',
    'confirm_booking',
    'reschedule_booking',
    'cancel_booking',
    'complete_booking',
    'manage_production',
    'transition_order_stage',
    'publish_stage_photos',
    'handle_complaints',
    'manage_catalog',
    'manage_manufacturers',
    'manage_staff',
    'manage_permissions',
    'assign_expert',
    'manage_pricing_policies',
    'manage_feature_flags',
    'approve_catalog',
  };

  /// الأفعال الكتابية: مقفولة إلا لو المفتاح موجود فعلاً في المصفوفة.
  ///
  /// الصلاحيات بتيجي من `staff_my_permissions()`، وهي اللي بتحسم دور
  /// التمثيل: لو المدير بدّل لدور، المجموعة دي بتبقى صلاحيات الدور ده بس.
  ///
  /// لو القراءة نفسها فشلت: **الأفعال بتتقفل** (مش بتفتح)، والقراءة بتفضل
  /// مفتوحة عشان الشاشات ماتفضلش فاضية. السبب بيتقال للمستخدم من
  /// `permissionsWarning`، والعلاج إعادة تحميل الصفحة.
  bool can(String permission) {
    if (!permissionsKnown) {
      return !actionKeys.contains(permission);
    }
    return permissions.contains(permission);
  }

  /// الشاشات للقراءة: بتفتح لو الصلاحيات مش معروفة، عشان مفيش شاشة تفضل فاضية.
  bool canRead(String permission) =>
      !permissionsKnown || permissions.contains(permission);

  bool hasRole(String role) => roles.contains(role);

  /// المالك — من أدواره الأساسية في `staff_roles`، مش من صلاحيات الدور اللي
  /// بيشتغل بيه. سويتش الدور للمالك بس، وبيبان له حتى وهو جوه دور.
  bool get isOwner => roles.contains('owner');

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
  'carpenter': 'production',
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

/// سقف انتظار كل قراءة في البوابة.
const _gateTimeout = Duration(seconds: 15);

/// بتقرا القيمة أو الخطأ من غير ما ترمي، عشان الخمس قراءات يشتغلوا مع بعض
/// وبعدين نقيّمهم بنفس ترتيب البوابات.
Future<(T?, Object?)> _attempt<T>(Future<T> Function() read) async {
  try {
    return (await read(), null);
  } catch (error) {
    return (null, error);
  }
}

/// Resolves the signed-in user's staff session, or null when the
/// account is not active staff. Re-evaluates on every auth change.
///
/// الخمس قراءات كلها محتاجة `userId` بس ومستقلة عن بعض، فبتتعمل في نفس
/// الوقت بدل طابور: قبل كده كل واحدة كانت بتضيف RTT كامل على فتح التطبيق.
/// نفس ترتيب البوابات ونفس رسايل الرفض بالحرف.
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

  final kindRead = _attempt<dynamic>(
    () => client.rpc<dynamic>('my_app_kind').timeout(_gateTimeout),
  );
  final memberRead = _attempt<Map<String, dynamic>?>(
    () => client
        .from('staff_members')
        .select('profile_id, employee_code')
        .eq('profile_id', userId)
        .eq('is_active', true)
        .maybeSingle()
        .timeout(_gateTimeout),
  );
  final rolesRead = _attempt<List<Map<String, dynamic>>>(
    () => client
        .from('staff_roles')
        .select('role')
        .eq('staff_id', userId)
        .timeout(_gateTimeout),
  );
  final profileRead = _attempt<Map<String, dynamic>?>(
    () => client
        .from('profiles')
        .select('full_name, email, phone')
        .eq('id', userId)
        .maybeSingle()
        .timeout(_gateTimeout),
  );
  final permissionsRead = _attempt<dynamic>(
    () => client.rpc<dynamic>('staff_my_permissions').timeout(_gateTimeout),
  );
  // الدور اللي بيمثّله: صف واحد في القاعدة، بيتقفل مع الخروج.
  final actingRead = _attempt<Map<String, dynamic>?>(
    () => client
        .from('staff_acting_role')
        .select('role')
        .eq('profile_id', userId)
        .maybeSingle()
        .timeout(_gateTimeout),
  );

  // Gate 1: the app-kind RPC must say staff.
  final kind = await kindRead;
  if (kind.$2 != null) {
    return StaffGateResult.failed('مش قادرين نسأل السيرفر عن نوع الحساب',
        code: 'server_error');
  }
  final kindValue =
      kind.$1 is String ? kind.$1 as String : (kind.$1?.toString() ?? '');
  if (kindValue != 'staff') {
    return kindValue == 'customer'
        ? const StaffGateResult.failed('الحساب ده مسجّل كعميل، مش موظف',
            code: 'customer')
        : const StaffGateResult.failed('مفيش حساب موظف بالبيانات دي',
            code: 'not_staff');
  }

  // Gate 2: an ACTIVE staff_members row must exist.
  final member = await memberRead;
  if (member.$2 != null) {
    return StaffGateResult.failed('مش قادرين نقرا بيانات الموظف',
        code: 'server_error');
  }
  if (member.$1 == null) {
    // نفرّق بين «مفيش صف» و«الصف موجود بس متوقف».
    Map<String, dynamic>? anyRow;
    try {
      anyRow = await client
          .from('staff_members')
          .select('is_active')
          .eq('profile_id', userId)
          .maybeSingle()
          .timeout(_gateTimeout);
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
  final rolesResult = await rolesRead;
  if (rolesResult.$2 != null) {
    return StaffGateResult.failed('مش قادرين نقرا أدوار الموظف',
        code: 'server_error');
  }
  final roles = [
    for (final r in rolesResult.$1 ?? const <Map<String, dynamic>>[])
      if (r['role'] is String) r['role'] as String,
  ];
  if (roles.isEmpty) {
    return const StaffGateResult.failed('الموظف موجود بس مالوش دور في staff_roles',
        code: 'no_role');
  }

  // Gate 4: profile (لو فاضي بنكمّل عادي).
  final profile = (await profileRead).$1;

  // الصلاحيات: قراءة واحدة مع الجلسة. لو فشلت القراءة بنكمّل بمنطقة
  // الموظف زي الأول بدل ما نقفل الشاشات على حد.
  final permissionsResult = await permissionsRead;
  var permissions = const <String>{};
  var permissionsLoaded = true;
  if (permissionsResult.$2 != null) {
    permissionsLoaded = false;
    debugPrint('[staff] staff_my_permissions failed — read-only mode');
  } else {
    final res = permissionsResult.$1;
    permissions = {
      if (res is List)
        for (final p in res)
          if (p is String) p,
    };
  }
  if (permissionsLoaded && permissions.isEmpty) {
    debugPrint('[staff] staff_my_permissions returned no keys for roles '
        '${roles.join(",")} — permission gate disabled');
  }

  final actingRole = ((await actingRead).$1?['role'] as String?);
  final area = actingRole == null ? _areaFor(roles) : _areaFor([actingRole]);

  return StaffGateResult.ok(StaffSession(
    userId: userId,
    actingRole: actingRole,
    permissions: permissions,
    permissionsLoaded: permissionsLoaded,
    fullName: (profile?['full_name'] as String?) ?? '',
    email: (profile?['email'] as String?) ??
        auth.client.auth.currentUser?.email ??
        '',
    employeeCode: (member.$1!['employee_code'] as String?) ?? '',
    roles: roles,
    area: area,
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

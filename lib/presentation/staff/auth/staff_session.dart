import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/boot_log.dart';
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
  });

  final String userId;
  final String fullName;
  final String email;
  final String employeeCode;
  final List<String> roles;

  /// One of: manager, employee, production, resources.
  final String area;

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
  return 'employee';
}

/// Resolves the signed-in user's staff session, or null when the
/// account is not active staff. Re-evaluates on every auth change.
final staffSessionProvider = FutureProvider<StaffSession?>((ref) async {
  ref.watch(authStateProvider);
  final auth = ref.watch(authRepositoryProvider);
  final client = ref.watch(supabaseClientProvider);
  if (!auth.isSignedIn) return null;
  final userId = auth.currentUserId;
  if (userId == null) return null;

  // Gate 1: the app-kind RPC must say staff.
  String kind;
  try {
    final res = await client
        .rpc<dynamic>('my_app_kind')
        .timeout(const Duration(seconds: 15));
    kind = res is String ? res : (res?.toString() ?? '');
  } catch (e) {
    debugPrint('SESSION: my_app_kind failed: $e');
    return null;
  }
  debugPrint('SESSION: kind=$kind');
  bootLog('session: kind=$kind');
  if (kind != 'staff') return null;

  // Gate 2: an ACTIVE staff_members row must exist.
  bootLog('session: member query start');
  final member = await client
      .from('staff_members')
      .select('profile_id, employee_code')
      .eq('profile_id', userId)
      .eq('is_active', true)
      .maybeSingle()
      .timeout(const Duration(seconds: 15));
  bootLog('session: member query done');
  if (member == null) {
    bootLog('session: no active staff_members row');
    return null;
  }
  bootLog('session: member ok');

  bootLog('session: roles query start');
  final roleRows = await client
      .from('staff_roles')
      .select('role')
      .eq('staff_id', userId)
      .timeout(const Duration(seconds: 15));
  bootLog('session: roles query done');
  final roles = [
    for (final r in roleRows as List)
      if (r is Map && r['role'] is String) r['role'] as String,
  ];
  if (roles.isEmpty) {
    bootLog('session: no roles');
    return null;
  }
  bootLog('session: roles=$roles');

  bootLog('session: profile query start');
  final profile = await client
      .from('profiles')
      .select('full_name, email, phone')
      .eq('id', userId)
      .maybeSingle()
      .timeout(const Duration(seconds: 15));
  bootLog('session: profile query done');
  bootLog('session: resolved area=${_areaFor(roles)}');

  return StaffSession(
    userId: userId,
    fullName: (profile?['full_name'] as String?) ?? '',
    email: (profile?['email'] as String?) ??
        auth.client.auth.currentUser?.email ??
        '',
    employeeCode: (member['employee_code'] as String?) ?? '',
    roles: roles,
    area: _areaFor(roles),
  );
});

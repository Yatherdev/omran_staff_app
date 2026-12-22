import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/staff_error_codes.dart';
import '../../../data/auth_repository.dart';
import '../auth/staff_session.dart';
import '../staff_realtime.dart';

/// M-49: customers = profiles that are not staff.
final managerCustomersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  final client = Supabase.instance.client;
  final profiles = await client
      .from('profiles')
      .select('id, full_name, phone, area, created_at')
      .order('created_at', ascending: false)
      .limit(200).timeout(const Duration(seconds: 10));
  final list = [for (final p in profiles as List) Map<String, dynamic>.from(p as Map)];
  final staffRows = await client.from('staff_members').select('profile_id').timeout(const Duration(seconds: 10));
  final staffIds = {
    for (final s in staffRows as List) (s as Map)['profile_id']
  };
  final custIds = [for (final p in list) p['id'] as String];
  final reqs = custIds.isEmpty
      ? <dynamic>[]
      : await client
          .from('requests')
          .select('customer_id')
          .inFilter('customer_id', custIds)
          .eq('draft', false).timeout(const Duration(seconds: 10));
  final countOf = <String, int>{};
  for (final r in reqs) {
    final cid = (r as Map)['customer_id'] as String;
    countOf[cid] = (countOf[cid] ?? 0) + 1;
  }
  return [
    for (final p in list)
      if (!staffIds.contains(p['id']))
        {...p, 'orders': countOf[p['id']] ?? 0}
  ];
});

/// M-51: staff members with roles.
final managerStaffProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('staff_members')
      .select('profile_id, is_active, employee_code, username, created_at')
      .order('created_at').timeout(const Duration(seconds: 10));
  final members = [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
  final profIds = [for (final m in members) m['profile_id'] as String];
  final results = await Future.wait([
    profIds.isEmpty
        ? Future.value(<dynamic>[])
        : client
            .from('profiles')
            .select('id, full_name, email, phone')
            .inFilter('id', profIds),
    client.from('staff_roles').select('staff_id, role'),
  ]);
  final profilesOf = <String, Map<String, dynamic>>{
    for (final p in results[0])
      (p as Map)['id'] as String: Map<String, dynamic>.from(p),
  };
  final nameOf = {for (final e in profilesOf.entries) e.key: e.value['full_name']};
  final rolesOf = <String, List<String>>{};
  for (final r in results[1]) {
    final m = r as Map;
    rolesOf.putIfAbsent(m['staff_id'] as String, () => []).add(m['role'] as String);
  }
  return [
    for (final m in members)
      {
        ...m,
        'name': nameOf[m['profile_id']],
        'email': profilesOf[m['profile_id']]?['email'],
        'phone': profilesOf[m['profile_id']]?['phone'],
        'roles': rolesOf[m['profile_id']] ?? const [],
      }
  ];
});

/// M-55/56: app_config key-values.
final appConfigProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(authStateProvider);
  final rows = await Supabase.instance.client
      .from('app_config')
      .select('key, value').timeout(const Duration(seconds: 10));
  return {for (final r in rows as List) (r as Map)['key']: (r)['value']};
});

/// M-55: كتابة قيم app_config.
///
/// الـ RLS بتسمح بالكتابة لدور owner بس، فأي دور تاني هيرجع خطأ
/// وده المتوقع، مش بنحاول نلف عليه.
///
/// العمود `value` نوعه jsonb، فبعتار النص كـ String بيخزّنه كـ JSON string،
/// وهو نفس الشكل اللي `get_public_config()` و`appConfigProvider` بيقروه.
/// upsert على المفتاح، فالتشغيل المتكرر آمن.
Future<void> saveAppConfigValues(Map<String, String> values) async {
  if (values.isEmpty) return;
  final client = Supabase.instance.client;
  final rows = [
    for (final e in values.entries) {'key': e.key, 'value': e.value},
  ];
  await client
      .from('app_config')
      .upsert(rows, onConflict: 'key')
      .timeout(const Duration(seconds: 10));
}

/// M-61: audit log (owner only per RLS).
final auditLogProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authStateProvider);
  try {
    final rows = await Supabase.instance.client
        .from('audit_logs')
        .select('id, actor_id, action, table_name, created_at')
        .order('created_at', ascending: false)
        .limit(100).timeout(const Duration(seconds: 10));
    final actors = [
      for (final r in rows as List)
        if ((r as Map)['actor_id'] != null) (r)['actor_id'] as String
    ];
    final profiles = actors.isEmpty
        ? <dynamic>[]
        : await Supabase.instance.client
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', actors).timeout(const Duration(seconds: 10));
    final nameOf = {
      for (final p in profiles) (p as Map)['id']: p['full_name']
    };
    return [
      for (final r in rows as List)
        {
          ...Map<String, dynamic>.from(r as Map),
          'actor_name': nameOf[(r)['actor_id']],
        }
    ];
  } catch (error) {
    // مش مالك = القايمة فاضية (RLS). أي خطأ تاني بيطلع للشاشة بدل ما يبان
    // كأن مفيش حركات خالص.
    if (!staffErrorIsPermission(error)) rethrow;
    return const [];
  }
});

// ---------------------------------------------------------------------------

/// طلبات إعادة تعيين الأرقام السرية المفتوحة — للمدير (RLS بيفلتر).
final openResetRequestsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  ref.watch(staffTeamTickProvider);
  final rows = await Supabase.instance.client
      .from('staff_password_reset_requests')
      .select('id, profile_id, created_at, reason')
      .eq('status', 'open')
      .order('created_at')
      .timeout(const Duration(seconds: 10));
  return [for (final r in rows as List) Map<String, dynamic>.from(r as Map)];
});

/// طلب إعادة التعيين المفتوح بتاع الموظف الحالي (لو فيه).
final myOpenResetRequestProvider =
    FutureProvider<Map<String, dynamic>?>((ref) async {
  final session = await ref.watch(staffSessionProvider.future);
  if (session == null) return null;
  ref.watch(staffTeamTickProvider);
  final row = await Supabase.instance.client
      .from('staff_password_reset_requests')
      .select('id, created_at, reason')
      .eq('profile_id', session.userId)
      .eq('status', 'open')
      .maybeSingle()
      .timeout(const Duration(seconds: 10));
  return row == null ? null : Map<String, dynamic>.from(row);
});

/// الموظف بيسجّل طلب إعادة تعيين لنفسه — طلب مفتوح واحد بس لكل موظف.
Future<void> requestOwnPasswordReset(String profileId) {
  return Supabase.instance.client
      .from('staff_password_reset_requests')
      .insert({
        'profile_id': profileId,
        'requested_by': profileId,
        'reason': 'طلب من صفحة الحساب',
      })
      .timeout(const Duration(seconds: 10));
}

/// «نسيت الرقم السري؟» — RPC بتسجّل الطلب من غير جلسة وبترجّع
/// نفس الرد دايماً عشان محدش يعرف مين موظف ومين لأ.
Future<void> requestPasswordResetByEmail(String email) {
  return Supabase.instance.client
      .rpc<dynamic>('request_password_reset', params: {'p_email': email})
      .timeout(const Duration(seconds: 10));
}

/// عدد المهام المفتوحة المسندة لموظف (`tasks.assignee_id` + status).
/// بيستخدم في تفاصيل الموظف بدل ما الكارت يفضل فاضي.
final staffOpenTasksProvider =
    FutureProvider.family<int, String>((ref, profileId) async {
  ref.watch(authStateProvider);
  final rows = await Supabase.instance.client
      .from('tasks')
      .select('id')
      .eq('assignee_id', profileId)
      .inFilter('status', ['open', 'in_progress'])
      .timeout(const Duration(seconds: 10));
  return (rows as List).length;
});

/// نسبة غرامة التأخير الأسبوعية من `app_config` (المفتاح اللي الميجريشن
/// 20261207000020 بيحطه). بترجع null لو الإعداد مش موجود — الشاشة بتقول «—».
final latePenaltyPercentProvider = FutureProvider<double?>((ref) async {
  ref.watch(authStateProvider);
  final row = await Supabase.instance.client
      .from('app_config')
      .select('value')
      .eq('key', 'late_penalty_percent_per_week')
      .maybeSingle()
      .timeout(const Duration(seconds: 10));
  final v = (row as Map?)?['value'];
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
});

/// إغلاق الطلب بعد التسليم — القاعدة هي الحكم:
/// `staff_close_order` بترفض لو الحالة مش delivered، أو فيه التزام دفع
/// مفتوح، أو باقي على التسليم، أو شكوى مفتوحة. الأخطاء بترجع بالكود
/// والسبب العربي، والشاشة بتعرضه زي ما هو.
Future<void> staffCloseOrder(String requestId) async {
  await Supabase.instance.client
      .rpc('staff_close_order', params: {'p_request_id': requestId})
      .timeout(const Duration(seconds: 10));
}

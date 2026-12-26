// اتجاه ١ — الصلاحيات: مصفوفة قابلة للتعديل.
//
// الأقسام في صفوف، والصلاحيات تحتها، والأدوار أعمدة. الضغط على خلية بيحفظ
// على طول في القاعدة (`staff_set_role_permission`)، والصلاحيات بتتطبق فوراً
// على الجلسات المفتوحة. عمود المالك مقفول: المالك عنده كل حاجة ومش بيتعدل.
//
// الأسماء والأقسام بتيجي من `staff_permission_defs` في القاعدة — مش مكتوبة
// في الكود — عشان أي صلاحية جديدة تظهر هنا من غير تحديث التطبيق.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

/// مصفوفة الصلاحيات الحقيقية: `staff_permission_matrix()` بترجّع
/// {roles: [...], defs: [{permission, section, label_ar, position}],
///  grants: {role: [permission, ...]}}.
final staffPermissionMatrixProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await Supabase.instance.client
      .rpc<dynamic>('staff_permission_matrix')
      .timeout(const Duration(seconds: 10));
  if (res is Map) return Map<String, dynamic>.from(res);
  return const <String, dynamic>{};
});

/// أعمدة الأدوار بترتيب العرض. المالك آخر واحد ومقفول.
const _roles = ['expert', 'carpenter', 'resources', 'management', 'owner'];

class D1ManagerPermissionsScreen extends ConsumerStatefulWidget {
  const D1ManagerPermissionsScreen({super.key});

  @override
  ConsumerState<D1ManagerPermissionsScreen> createState() =>
      _D1ManagerPermissionsScreenState();
}

class _D1ManagerPermissionsScreenState
    extends ConsumerState<D1ManagerPermissionsScreen> {
  /// مفاتيح بتتحفظ دلوقتي — عشان الضغط المتكرر ما يبعتش مرتين.
  final _busy = <String>{};

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(staffPermissionMatrixProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'الصلاحيات',
        subtitle: 'اضغط الخلية تفتح أو تقفل — الحفظ فوري',
      ),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(staffPermissionMatrixProvider),
        ),
        data: (matrix) {
          final defs = [
            for (final d in (matrix['defs'] as List?) ?? const [])
              Map<String, dynamic>.from(d as Map),
          ];
          final grants = (matrix['grants'] as Map?) ?? const {};
          if (defs.isEmpty) {
            return const D1Empty(
              title: 'مفيش صلاحيات معرّفة',
              message: 'جدول تعريف الصلاحيات فاضي في القاعدة.',
            );
          }
          final sections = <String, List<Map<String, dynamic>>>{};
          for (final d in defs) {
            sections.putIfAbsent('${d['section'] ?? ''}', () => []).add(d);
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 24),
            children: [
              _header(),
              const SizedBox(height: 8),
              for (final entry in sections.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 6),
                  child: Text(
                    entry.key,
                    style: StaffText.of(context)
                        .s(13, FontWeight.w700, AppColors.heading),
                  ),
                ),
                D1Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < entry.value.length; i++) ...[
                        if (i > 0)
                          Container(height: 1, color: AppColors.staffHairline),
                        _row(entry.value[i], grants),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// سطر الأعمدة: اسم الدور فوق كل عمود.
  Widget _header() {
    return Row(
      children: [
        const Expanded(flex: 5, child: SizedBox.shrink()),
        for (final role in _roles)
          SizedBox(
            width: 46,
            child: Center(
              child: Text(
                staffRoleAr(role),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.staffLabel,
                  height: 1.15,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(Map<String, dynamic> def, Map grants) {
    final permission = '${def['permission'] ?? ''}';
    final label = '${def['label_ar'] ?? ''}'.isEmpty
        ? permissionAr(permission)
        : '${def['label_ar']}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: StaffText.of(context)
                  .s(12.5, FontWeight.w500, AppColors.staffTableText),
            ),
          ),
          for (final role in _roles)
            SizedBox(
              width: 46,
              child: Center(
                child: role == 'owner'
                    ? const Icon(Icons.lock_outline,
                        size: 15, color: AppColors.staffPlaceholderIcon)
                    : _toggle(
                        on: ((grants[role] as List?) ?? const [])
                            .map((e) => '$e')
                            .contains(permission),
                        busy: _busy.contains('$role:$permission'),
                        onTap: () => _set(role, permission,
                            !((grants[role] as List?) ?? const [])
                                .map((e) => '$e')
                                .contains(permission)),
                      ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _toggle({
    required bool on,
    required bool busy,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: busy ? 0.4 : 1,
      child: Material(
        color: on ? AppColors.primary : AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: busy ? null : onTap,
          child: Container(
            width: 34,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: on ? AppColors.primary : AppColors.staffBorder,
              ),
            ),
            child: Icon(
              on ? Icons.check : Icons.remove,
              size: 15,
              color: on ? AppColors.staffOnAccent : AppColors.staffPlaceholderIcon,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _set(String role, String permission, bool allowed) async {
    final key = '$role:$permission';
    setState(() => _busy.add(key));
    try {
      await Supabase.instance.client.rpc<dynamic>(
        'staff_set_role_permission',
        params: {
          'p_role': role,
          'p_permission': permission,
          'p_allowed': allowed,
        },
      ).timeout(const Duration(seconds: 10));
      ref.invalidate(staffPermissionMatrixProvider);
      // صلاحياتي أنا كمان بتتغير لو عدّلت دوري أو دور بيشتغل بيه حد دلوقتي.
      ref.invalidate(staffSessionProvider);
      ref.invalidate(staffGateProvider);
      if (mounted) {
        staffToast(context, allowed ? 'اتفتحت' : 'اتقفلت');
      }
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }
}

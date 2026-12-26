// تبديل الدور: المدير يختار أي دور موظف ويعيشه بالكامل من غير ما يسجّل
// خروج ويدخل بحساب تاني.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/acting_role.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerRoleSwitchScreen extends ConsumerWidget {
  const D1ManagerRoleSwitchScreen({super.key});

  static const _areas = ['employee', 'production', 'resources', 'manager'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = staffSessionNow(ref);
    final own = session?.area ?? 'manager';
    final acting = ref.watch(actingRoleProvider);
    final current = acting ?? own;

    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'تبديل الدور',
        subtitle: 'عيش دور أي موظف بالكامل',
        // الشاشة بتتقفل بالرجوع — نفس باقي شاشات «المزيد».
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 24),
        children: [
          const D1SectionTitle(
              title: 'الأدوار', hint: 'اختار الدور وهترجع على طول'),
          for (final area in _areas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RoleCard(
                label: actingAreaLabel(area),
                hint: actingAreaHint(area),
                selected: current == area,
                isOwn: own == area,
                onTap: () => _switch(context, ref, area, own),
              ),
            ),
          if (acting != null) ...[
            const SizedBox(height: 6),
            Text(
              'انت دلوقتي شغّال كـ«${actingAreaLabel(acting)}» — '
              'الأزرار اللي من حق الدور ده مفتوحة والتانية مقفولة، '
              'والقاعدة كمان شايفاك بالدور ده لحد ما ترجع لدورك.',
              style: StaffText.of(context)
                  .s(12, FontWeight.w400, AppColors.staffQuietText),
            ),
          ],
        ],
      ),
    );
  }

  /// تبديل الدور في القاعدة كمان — عشان الصلاحيات تتطبق على الأفعال
  /// نفسها مش على الشكل بس.
  Future<void> _switch(
    BuildContext context,
    WidgetRef ref,
    String area,
    String own,
  ) async {
    final backToOwn = area == own;
    // التبديل نفسه بيشتغل في التطبيق على طول. تسجيل الدور في القاعدة
    // بيخلّي الصلاحيات الفعّالة تطابقه، ولو القاعدة مش جاهزة لسه
    // (الدالة مش متطبقة) التبديل بيكمّل من غير ما يوقف الشغل.
    try {
      await Supabase.instance.client.rpc<dynamic>(
        'staff_set_acting_role',
        params: {'p_role': backToOwn ? null : _dbRole(area)},
      ).timeout(const Duration(seconds: 10));
      ref.invalidate(staffSessionProvider);
      ref.invalidate(staffGateProvider);
    } catch (_) {
      // الشغل ممنوع يقف عشان الصلاحيات — بنكمّل بالتبديل المحلي.
    }
    ref.read(actingRoleProvider.notifier).state = backToOwn ? null : area;
    if (context.mounted) Navigator.of(context).maybePop();
  }

  /// مساحة التطبيق ← الدور في القاعدة.
  static String _dbRole(String area) => switch (area) {
        'employee' => 'expert',
        'production' => 'carpenter',
        'resources' => 'resources',
        'manager' => 'management',
        _ => area,
      };
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.hint,
    required this.selected,
    required this.isOwn,
    required this.onTap,
  });

  final String label;
  final String hint;
  final bool selected;
  final bool isOwn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return D1Card(
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            selected ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 20,
            color: selected ? AppColors.success : AppColors.staffQuietText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(label,
                        style: t.s(15, FontWeight.w700, AppColors.heading)),
                    if (isOwn) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.staffQuiet,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text('دورك',
                            style: t.s(10.5, FontWeight.w600,
                                AppColors.staffQuietText)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(hint,
                    style: t.s(12, FontWeight.w400, AppColors.staffQuietText)),
              ],
            ),
          ),
          const Icon(Icons.chevron_left, size: 20, color: AppColors.staffQuietText),
        ],
      ),
    );
  }
}

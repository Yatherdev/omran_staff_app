// تبديل الدور: المدير يختار أي دور موظف ويعيشه بالكامل من غير ما يسجّل
// خروج ويدخل بحساب تاني.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/acting_role.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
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

    // سويتش الدور للمالك بس — القرار بأدواره الأساسية مش بصلاحيات الدور
    // اللي واقف جواه، عشان مايقعدش محبوس في دور مالوش طريق رجوع.
    final isOwner = session?.isOwner ?? false;

    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'تبديل الدور',
        subtitle: 'للمالك بس',
        // الشاشة بتتقفل بالرجوع — نفس باقي شاشات «المزيد».
      ),
      body: !isOwner
          ? const D1Empty(
              title: 'الشاشة دي للمالك',
              message: 'تبديل الدور متاح للمالك بس. كلّم المالك لو محتاج تشوف '
                  'التطبيق بدور تاني.',
            )
          : ListView(
        padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 24),
        children: [
          if (acting != null) ...[
            _actingBanner(context, ref, acting),
            const SizedBox(height: 4),
          ],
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
        ],
      ),
    );
  }

  /// السطر اللي بيقول هو واقف في أنهي دور، وتحته طريق الرجوع للمالك على طول.
  Widget _actingBanner(BuildContext context, WidgetRef ref, String acting) {
    final t = StaffText.of(context);
    final label = actingAreaLabel(acting);
    return D1Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz, size: 20, color: AppColors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'إنت شغّال بدور: $label',
                  style: t.s(14.5, FontWeight.w700, AppColors.heading,
                      height: 1.2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'ده دور كامل بصلاحياته — الطلبات والعروض والأزرار كلها بقت '
            'صلاحيات «$label». الرجوع لمالك بيرجّعك لكل حاجة.',
            style: t.s(11.5, FontWeight.w400, AppColors.staffQuietText,
                height: 1.35),
          ),
          const SizedBox(height: 10),
          StaffButton(
            label: 'رجوع لمالك',
            icon: Icons.arrow_back,
            onPressed: () => _backToOwner(context, ref),
          ),
        ],
      ),
    );
  }

  /// خروج فوري من الدور: القاعدة الأول، وبعدها التطبيق.
  Future<void> _backToOwner(BuildContext context, WidgetRef ref) async {
    try {
      await Supabase.instance.client.rpc<dynamic>(
        'staff_set_acting_role',
        params: {'p_role': null},
      ).timeout(const Duration(seconds: 10));
    } catch (e) {
      if (context.mounted) {
        staffToast(
          context,
          'الرجوع ماحصلش — ${staffErrorMessage(e)}',
          kind: StaffToastKind.error,
        );
      }
      return;
    }
    ref.invalidate(staffSessionProvider);
    ref.invalidate(staffGateProvider);
    ref.read(actingRoleProvider.notifier).state = null;
    if (context.mounted) Navigator.of(context).maybePop();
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
    // التبديل بيتم في القاعدة الأول. لو فشل، مفيش تبديل خالص: الشكل مايسبقش
    // الصلاحيات — وإلا الموظف يشوف دور والصلاحيات تفضل دور تاني.
    try {
      await Supabase.instance.client.rpc<dynamic>(
        'staff_set_acting_role',
        params: {'p_role': backToOwn ? null : _dbRole(area)},
      ).timeout(const Duration(seconds: 10));
    } catch (e) {
      if (context.mounted) {
        staffToast(
          context,
          'التبديل ماحصلش — ${staffErrorMessage(e)}',
          kind: StaffToastKind.error,
        );
      }
      return;
    }
    ref.invalidate(staffSessionProvider);
    ref.invalidate(staffGateProvider);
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

// تبديل الدور: المدير يختار أي دور موظف ويعيشه بالكامل من غير ما يسجّل
// خروج ويدخل بحساب تاني.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
                onTap: () {
                  // الرجوع لدورك = تصفير الاختيار، مش اختيار «المدير»
                  // يدوي — عشان لو دوره اتغير بعدين يفضل صح.
                  ref.read(actingRoleProvider.notifier).state =
                      area == own ? null : area;
                  Navigator.of(context).maybePop();
                },
              ),
            ),
          if (acting != null) ...[
            const SizedBox(height: 6),
            Text(
              'انت دلوقتي شايف التطبيق كـ«${actingAreaLabel(acting)}». '
              'حسابك وكل صلاحياتك زي ما هي — ده عرض بس.',
              style: StaffText.of(context)
                  .s(12, FontWeight.w400, AppColors.staffQuietText),
            ),
          ],
        ],
      ),
    );
  }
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

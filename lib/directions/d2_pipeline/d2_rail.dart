// شريط التنقل الجانبي (اتجاه ٢): أزرار منظّمة في مجموعات.
//
// كل زر سطر واحد: أيقونة في مربع صغير + الاسم + عدّاد اختياري للشغل اللي
// مستني. الزر المفتوح معبّى بالبني ونصه فاتح. فوق الشعار واسم الورشة،
// وتحت سطر المستخدم — والاتنين بيتشالوا في الوضع الأفقي عشان كل الأزرار
// تبان من غير سكرول.

import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';

/// زر واحد في الشريط.
class StaffNavEntry {
  const StaffNavEntry({
    required this.id,
    required this.label,
    required this.icon,
    this.badge,
    this.onTap,
  });

  final String id;
  final String label;
  final IconData icon;

  /// عدّاد صغير على شمال السطر (عدد الشغل المستني). null = مفيش عدّاد.
  final int? badge;

  final VoidCallback? onTap;
}

/// مجموعة أزرار بعنوان صغير فوقها.
class StaffNavGroup {
  const StaffNavGroup(this.title, this.entries);

  final String title;
  final List<StaffNavEntry> entries;
}

class StaffRailV2 extends StatelessWidget {
  const StaffRailV2({
    super.key,
    required this.width,
    required this.groups,
    required this.activeId,
    this.chrome = true,
    this.brandTitle = 'عُمران',
    this.brandSubtitle = 'إدارة الورشة',
    this.userName = '',
    this.userRole = '',
    this.onSignOut,
    this.onSwitchRole,
    this.actingRoleLabel = '',
  });

  /// شريط أيقونات بس (موبايل): من غير أسماء ولا عناوين مجموعات.
  bool get _iconsOnly => width < 120;

  final double width;
  final List<StaffNavGroup> groups;
  final String activeId;

  /// الشعار وسطر المستخدم. في الأفقي بيتشالوا عشان المساحة.
  final bool chrome;

  final String brandTitle;
  final String brandSubtitle;
  final String userName;
  final String userRole;
  final VoidCallback? onSignOut;

  /// سويتش الأدوار جوه الشريط نفسه، فوق سطر المستخدم.
  final VoidCallback? onSwitchRole;

  /// الدور اللي بشتغل بيه دلوقتي (فاضي = دوري).
  final String actingRoleLabel;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        border: BorderDirectional(
          end: BorderSide(color: AppColors.staffBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (chrome) _brand(t),
          if (chrome)
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.staffBorder,
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 5),
              children: [
                for (var i = 0; i < groups.length; i++) ...[
                  // فاصل طبيعي بين المجموعات — مش لازقين في بعض.
                  if (i > 0) const SizedBox(height: 16),
                  Builder(builder: (context) {
                    final group = groups[i];
                    return Padding(
                    padding: EdgeInsets.fromLTRB(6, i == 0 ? 4 : 0, 6, 4),
                      child: Text(
                        group.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.s(
                          11.5,
                          FontWeight.w700,
                          AppColors.muted,
                          height: 1.1,
                        ),
                      ),
                    );
                  }),
                  for (final entry in groups[i].entries)
                    _button(t, entry, entry.id == activeId),
                ],
              ],
            ),
          ),
          if (onSwitchRole != null) _switchRole(t),
          if (chrome)
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.staffBorder,
            ),
          if (chrome) _user(t),
        ],
      ),
    );
  }

  Widget _brand(StaffText t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              'ع',
              style: t.s(
                14,
                FontWeight.w700,
                AppColors.staffOnAccent,
                height: 1,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brandTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.s(
                    12.5,
                    FontWeight.w700,
                    AppColors.heading,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  brandSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.s(
                    10.5,
                    FontWeight.w400,
                    AppColors.muted,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// زر تبديل الدور: سطر واحد تحت الأزرار وفوق سطر المستخدم.
  Widget _switchRole(StaffText t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
      child: Material(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onSwitchRole,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            height: 44,
            padding: const EdgeInsetsDirectional.only(start: 10, end: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.staffBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.swap_horiz,
                    size: 21, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    actingRoleLabel.isEmpty
                        ? 'تبديل الدور'
                        : 'شغّال بدور: $actingRoleLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.s(14, FontWeight.w600, AppColors.heading,
                        height: 1.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _user(StaffText t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.staffAccentChipFill,
              shape: BoxShape.circle,
            ),
            child: Text(
              userName.isEmpty ? '—' : userName.characters.first,
              style: t.s(12.5, FontWeight.w700, AppColors.primary, height: 1),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName.isEmpty ? '—' : userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.s(
                    12,
                    FontWeight.w600,
                    AppColors.heading,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  userRole.isEmpty ? '—' : userRole,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.s(
                    10.5,
                    FontWeight.w400,
                    AppColors.muted,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          if (onSignOut != null)
            InkWell(
              onTap: onSignOut,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.logout, size: 16, color: AppColors.muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _button(StaffText t, StaffNavEntry entry, bool active) {
    final fg = active ? AppColors.staffOnAccent : AppColors.heading;
    final chip = active ? Colors.white24 : AppColors.staffAccentChipFill;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: active ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: entry.onTap,
          borderRadius: BorderRadius.circular(9),
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 7, end: 9),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: chip,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      entry.icon,
                      size: 22,
                      color: active
                          ? AppColors.staffOnAccent
                          : AppColors.accent,
                    ),
                  ),
                  if (!_iconsOnly) ...[
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      entry.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.s(
                        15.5,
                        active ? FontWeight.w700 : FontWeight.w500,
                        fg,
                        height: 1.1,
                      ),
                    ),
                  ),
                  ],
                  if (entry.badge != null && entry.badge! > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        formatNumberAr(entry.badge),
                        style: t.s(
                          10.5,
                          FontWeight.w700,
                          active ? AppColors.staffOnAccent : AppColors.primary,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

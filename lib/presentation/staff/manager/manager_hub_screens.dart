import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../auth/staff_session.dart';
import '../staff_data_display.dart';
import '../staff_permissions_banner.dart';
import '../staff_scaffold.dart';

/// Generic hub screen: a titled list of links to the role's sub-screens.
/// Used for tabs that own many destinations (المتابعة / المزيد).
class StaffHubScreen extends ConsumerWidget {
  const StaffHubScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
  });

  final String title;
  final String subtitle;
  final List<StaffHubItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = staffSessionNow(ref);
    // الشاشات للقراءة: لو الجلسة لسه بتحمّل أو الصلاحيات مش معروفة البند بيفضل
    // ظاهر؛ القفل بيقع على الأفعال الكتابية بس.
    final visible = items
        .where((i) =>
            i.permission == null || session == null || session.canRead(i.permission!))
        // بند مقيّد بأدوار: بيظهر بس لو الجلسة معروفة وواحد من أدوارها في
        // القايمة. من غير أدوار (الحالة القديمة) البند بيفضل زي ما هو.
        .where((i) =>
            i.roles == null ||
            session == null ||
            session.roles.any(i.roles!.contains))
        .toList();
    return StaffScaffold(
      appBar: StaffAppBar(title: title, subtitle: subtitle, onClose: () {}),
      body: StaffBody(
        children: [
          const StaffPermissionsBanner(),
          for (final item in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: StaffCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.label, style: StaffText.of(context).cardTitle),
                  subtitle: item.subtitle == null
                      ? null
                      : Text(item.subtitle!, style: StaffText.of(context).cardKey),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: item.onTap ??
                      (item.screen == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => item.screen!),
                              )),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class StaffHubItem {
  const StaffHubItem({
    required this.label,
    this.subtitle,
    this.screen,
    this.onTap,
    this.permission,
    this.roles,
  });

  final String label;
  final String? subtitle;
  final Widget? screen;
  final VoidCallback? onTap;

  /// مفتاح الصلاحية اللي البند ده محتاجها؛ null يعني متاح لأي حد في المساحة.
  final String? permission;

  /// أدوار `staff_roles` المسموح لها تشوف البند؛ null يعني كل أدوار المساحة.
  /// بيتستخدم للبنود اللي مش مبنية على مفتاح صلاحية.
  final List<String>? roles;
}

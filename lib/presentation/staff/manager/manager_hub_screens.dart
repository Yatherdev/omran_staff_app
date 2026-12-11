import 'package:flutter/material.dart';

import '../../../core/boot_log.dart';
import '../../theme/staff_type.dart';
import '../staff_data_display.dart';
import '../staff_scaffold.dart';

/// Generic hub screen: a titled list of links to the role's sub-screens.
/// Used for tabs that own many destinations (المتابعة / المزيد).
class StaffHubScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(title: title, subtitle: subtitle, onClose: () {}),
      body: StaffBody(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: StaffCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.label, style: StaffText.cardTitle),
                  subtitle: item.subtitle == null
                      ? null
                      : Text(item.subtitle!, style: StaffText.cardKey),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: item.onTap ??
                      (item.screen == null
                          ? null
                          : () {
                              bootLog('hub: tap ${item.label}');
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) {
                                  bootLog(
                                      'hub: build ${item.screen.runtimeType}');
                                  return item.screen!;
                                }),
                              );
                            }),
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
  });

  final String label;
  final String? subtitle;
  final Widget? screen;
  final VoidCallback? onTap;
}

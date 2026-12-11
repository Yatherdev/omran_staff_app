import 'package:flutter/material.dart';

import '../../core/boot_log.dart';
import '../theme/colors.dart';
import '../theme/staff_type.dart';
import 'staff_metrics.dart';
import 'staff_scaffold.dart';

// ---------------------------------------------------------------------------
// Navigation destinations — same five roles share this shell; each role
// passes its own ordered list.
// ---------------------------------------------------------------------------

class StaffDestination {
  const StaffDestination({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Responsive staff shell (staff spec RESPONSIVE + SHARED COMPONENTS 4):
/// - compact: 62-high bottom navigation, five equal items.
/// - medium/expanded: NavigationRail on the start side, 88 collapsed /
///   220 with labels, 1px end border #DDD5CA; the app bar stays on top.
class StaffShell extends StatelessWidget {
  const StaffShell({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.child,
    this.railExtended = true,
  });

  final List<StaffDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;

  /// 220 wide with labels vs 88 icon-only (staff spec).
  final bool railExtended;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (e) =>
          bootLog('ptr down ${e.position} kind=${e.kind}'),
      child: LayoutBuilder(
      builder: (context, constraints) {
        final bp = StaffBreakpoints.ofWidth(constraints.maxWidth);
        if (bp == StaffBreakpoint.compact) {
          return StaffScaffold(
            body: child,
            bottomNavigationBar: StaffBottomNav(
              destinations: destinations,
              currentIndex: currentIndex,
              onTap: onDestinationSelected,
            ),
          );
        }
        return StaffScaffold(
          body: Row(
            children: [
              StaffRail(
                destinations: destinations,
                currentIndex: currentIndex,
                onTap: onDestinationSelected,
                extended: railExtended,
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppColors.staffBorder,
              ),
              Expanded(child: child),
            ],
          ),
        );
      },
      ),
    );
  }
}

/// Bottom navigation: 62 high, white, 1px top #DDD5CA, 6 bottom padding,
/// five equal items — icon 22 above 11 label, 3 gap; inactive #8A7C6F,
/// active walnut 700.
class StaffBottomNav extends StatelessWidget {
  const StaffBottomNav({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onTap,
  });

  final List<StaffDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: StaffMetrics.navHeight,
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        border: Border(top: BorderSide(color: AppColors.staffBorder)),
      ),
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          for (var i = 0; i < destinations.length; i++)
            Expanded(
              child: _NavItem(
                destination: destinations[i],
                active: i == currentIndex,
                onTap: () {
                  bootLog('nav tap $i ${destinations[i].label}');
                  onTap(i);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.active,
    required this.onTap,
  });

  final StaffDestination destination;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        active ? AppColors.primary : AppColors.staffQuietText;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(destination.icon, size: 22, color: color),
          const SizedBox(height: 3),
          Text(
            destination.label,
            style: StaffText.s(
              11,
              active ? FontWeight.w700 : FontWeight.w400,
              color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Start-side rail for medium/expanded: white, 1px end border (drawn by the
/// shell's divider), 88 collapsed / 220 with labels; active item gets a
/// 3px accent start edge.
class StaffRail extends StatelessWidget {
  const StaffRail({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onTap,
    this.extended = true,
  });

  final List<StaffDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended
          ? StaffMetrics.railExtendedWidth
          : StaffMetrics.railCollapsedWidth,
      color: AppColors.staffCard,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          for (var i = 0; i < destinations.length; i++)
            _RailItem(
              destination: destinations[i],
              active: i == currentIndex,
              extended: extended,
              onTap: () {
                bootLog('rail tap $i ${destinations[i].label}');
                onTap(i);
              },
            ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.destination,
    required this.active,
    required this.extended,
    required this.onTap,
  });

  final StaffDestination destination;
  final bool active;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        active ? AppColors.primary : AppColors.staffQuietText;
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: EdgeInsets.symmetric(
          horizontal: extended ? 12 : 0,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: active ? AppColors.staffAccentChipFill : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: BorderDirectional(
            start: active
                ? const BorderSide(color: AppColors.primary, width: 3)
                : BorderSide.none,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(destination.icon, size: 22, color: color),
            const SizedBox(height: 3),
            if (extended)
              Text(
                destination.label,
                style: StaffText.s(
                  11,
                  active ? FontWeight.w700 : FontWeight.w400,
                  color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Master and detail (expanded only): list pane 360–400 on the start side
// with its own scroll, detail fills the rest. Below expanded the drawn push
// navigation stays — callers return [StaffMasterDetail.detailOnly] there.
// ---------------------------------------------------------------------------

class StaffMasterDetail extends StatelessWidget {
  const StaffMasterDetail({
    super.key,
    required this.listPane,
    required this.detailPane,
    this.listWidth = StaffMetrics.masterListWidth,
  });

  final Widget listPane;
  final Widget detailPane;
  final double listWidth;

  @override
  Widget build(BuildContext context) {
    final bp = StaffBreakpoints.of(context);
    if (bp != StaffBreakpoint.expanded) {
      // Below expanded the pushed detail screen is shown alone.
      return detailPane;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: listWidth.clamp(360, 400),
          decoration: const BoxDecoration(
            color: AppColors.staffCard,
            border: BorderDirectional(
              end: BorderSide(color: AppColors.staffBorder),
            ),
          ),
          child: listPane,
        ),
        Expanded(child: detailPane),
      ],
    );
  }
}

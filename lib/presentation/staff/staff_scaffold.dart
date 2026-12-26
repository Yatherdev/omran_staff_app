import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';
import 'staff_metrics.dart';

/// Screen scaffold: ground background, optional walnut app bar and bottom
/// navigation. RTL is provided by the app root Directionality.
class StaffScaffold extends StatelessWidget {
  const StaffScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.endDrawer,
    this.onEndDrawerChanged,
    this.drawer,
    this.onDrawerChanged,
  });

  final StaffAppBar? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;

  /// دراور من جناب الشاشة (نهاية الاتجاه) — بيستخدمه التسعير على الموبايل
  /// عشان العمود الجانبي يتسحب بدل ما ياخد مساحة الشغل.
  final Widget? endDrawer;

  /// بيتنادى لما الدراور يتفتح أو يتقفل — الشاشة بتخفي زرار القفل بتاع
  /// الهيدر وهو مفتوح عشان مايبقاش فيه زرارين قفل ورا بعض.
  final ValueChanged<bool>? onEndDrawerChanged;

  /// دراور من جنب البداية (يمين في العربي) — بيستخدمه شريط التنقل على
  /// الموبايل بدل ما ياخد مساحة من الشاشة.
  final Widget? drawer;
  final ValueChanged<bool>? onDrawerChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: appBar,
      body: body,
      endDrawer: endDrawer,
      onEndDrawerChanged: onEndDrawerChanged,
      drawer: drawer,
      onDrawerChanged: onDrawerChanged,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

/// Walnut app bar, 56 high. Title 19/700 on-accent, optional 11.5 subtitle
/// one line below. Leading is a 32x32 icon button: close X on flows that
/// dismiss, back chevron on detail screens, none on tabs.
class StaffAppBar extends StatelessWidget implements PreferredSizeWidget {
  const StaffAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.onClose,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(StaffMetrics.appBarHeight);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: StaffMetrics.appBarHeight,
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (onClose != null)
            StaffIconButton(
                icon: Icons.close, onTap: onClose!, semanticLabel: 'إغلاق')
          else if (onBack != null)
            StaffIconButton(
                icon: Icons.arrow_back,
                onTap: onBack!,
                semanticLabel: 'رجوع'),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: StaffText.of(context).appBarTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: StaffText.of(context).appBarSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          for (final action in actions) ...[
            const SizedBox(width: 10),
            action,
          ],
        ],
      ),
    );
  }
}

/// 32x32 app-bar icon button: radius 9, translucent on-accent fill.
class StaffIconButton extends StatelessWidget {
  const StaffIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = AppColors.staffOnAccent,
    this.fill,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color? fill;

  /// الاسم اللي قارئ الشاشة بيقوله — الزرار أيقونة بس.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fill ?? const Color(0x24F6EEE0),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          width: StaffMetrics.iconButtonSize,
          height: StaffMetrics.iconButtonSize,
          child: Semantics(
            button: true,
            label: semanticLabel,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}

/// Screen body: padding 16/24/32 by breakpoint, 16 top, 12 bottom, column
/// gap 16, content column capped and centred per [width]. Does not scroll —
/// overflow is a design error to report, per spec.
class StaffBody extends StatelessWidget {
  const StaffBody({
    super.key,
    required this.children,
    this.width = StaffContentWidth.list,
    this.onRefresh,
  });

  final List<Widget> children;
  final StaffContentWidth width;

  /// When set, the body becomes pull-to-refresh: dragging down runs this
  /// and shows the themed refresh indicator until the future completes.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final bp = StaffBreakpoints.of(context);
    final maxWidth = switch (width) {
      StaffContentWidth.form => StaffMetrics.contentForm,
      StaffContentWidth.list => StaffMetrics.contentList,
      StaffContentWidth.reading => StaffMetrics.contentReading,
    };
    return Container(
      color: AppColors.page,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: StaffMetrics.bodyPadding(bp),
            child: LayoutBuilder(
              builder: (context, constraints) {
                Widget scroll = SingleChildScrollView(
                  physics: onRefresh != null
                      ? const AlwaysScrollableScrollPhysics()
                      : null,
                  child: ConstrainedBox(
                    // لو الأب مدّد ارتفاع غير محدود (شاشة جوه Column/سكرول)،
                    // minHeight: Infinity بيوقع الشاشة. بنسيبها صفر ونسكرول عادي.
                    constraints: BoxConstraints(
                        minHeight: constraints.hasBoundedHeight
                            ? constraints.maxHeight
                            : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < children.length; i++) ...[
                          if (i > 0) const SizedBox(height: 16),
                          children[i],
                        ],
                      ],
                    ),
                  ),
                );
                final refresh = onRefresh;
                if (refresh != null) {
                  scroll = RefreshIndicator(
                    onRefresh: refresh,
                    color: AppColors.primary,
                    backgroundColor: AppColors.staffCard,
                    child: scroll,
                  );
                }
                return scroll;
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Content column caps (staff spec RESPONSIVE).
enum StaffContentWidth { form, list, reading }

/// Forces LTR layout for codes, order/quote/contract/ticket numbers, file
/// names and phone numbers — the string itself stays exactly as drawn.
class StaffLtr extends StatelessWidget {
  const StaffLtr({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: child);
}

/// LTR text for codes and amounts inside table cells.
class StaffLtrText extends StatelessWidget {
  const StaffLtrText(
    this.text, {
    super.key,
    this.style,
    this.align = TextAlign.right,
    this.maxLines = 1,
  });

  final String text;
  final TextStyle? style;
  final TextAlign align;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return StaffLtr(
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        textAlign: align,
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      ),
    );
  }
}

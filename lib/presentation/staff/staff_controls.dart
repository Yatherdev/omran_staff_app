import 'package:flutter/material.dart';

import '../../core/formatters.dart';

import '../../core/theme/theme.dart';
import 'staff_metrics.dart';

// ---------------------------------------------------------------------------
// Buttons (component 11)
// ---------------------------------------------------------------------------

enum StaffButtonKind { primary, secondary, tertiary, destructive }

/// Primary/secondary 46 high, tertiary 42, radius 9. Disabled (null
/// onPressed) fills quiet with placeholder-icon label colour.
class StaffButton extends StatelessWidget {
  const StaffButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = StaffButtonKind.primary,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final StaffButtonKind kind;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final height = kind == StaffButtonKind.tertiary
        ? StaffMetrics.tertiaryHeight
        : StaffMetrics.buttonHeight;

    final (fill, border, textStyle, iconColor) = switch (kind) {
      StaffButtonKind.primary => (
          AppColors.primary,
          null,
          StaffText.of(context).buttonPrimary,
          AppColors.staffOnAccent,
        ),
      StaffButtonKind.secondary => (
          AppColors.staffCard,
          AppColors.staffBorder,
          StaffText.of(context).buttonSecondary,
          AppColors.staffTableText,
        ),
      StaffButtonKind.tertiary => (
          AppColors.staffQuiet,
          null,
          StaffText.of(context).buttonTertiary,
          AppColors.staffTableText,
        ),
      StaffButtonKind.destructive => (
          AppColors.staffBadText,
          null,
          StaffText.of(context).buttonPrimary,
          AppColors.staffOnAccent,
        ),
    };

    final effectiveFill = enabled ? fill : AppColors.staffQuiet;
    final effectiveBorder = enabled ? border : null;
    final effectiveStyle = enabled
        ? textStyle
        : textStyle.copyWith(color: AppColors.staffPlaceholderIcon);
    final effectiveIconColor = enabled ? iconColor : AppColors.staffPlaceholderIcon;

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: effectiveIconColor),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            style: effectiveStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return SizedBox(
      width: expand ? double.infinity : null,
      height: height,
      child: Material(
        color: effectiveFill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
              border: effectiveBorder == null
                  ? null
                  : Border.all(color: effectiveBorder),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Two buttons in a row: equal columns, 10 gap.
class StaffButtonRow extends StatelessWidget {
  const StaffButtonRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          // الزرار اللي جاي متلفوف بـExpanded/Flexible بيتساب زي ما هو،
          // عشان مايتلفّش مرتين على نفس الـRenderObject.
          if (children[i] is Expanded || children[i] is Flexible)
            children[i]
          else
            Expanded(child: children[i]),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Filter chips (component 10)
// ---------------------------------------------------------------------------

/// 11.5 chips, padding 7/13, radius 8, white fill + #DDD5CA border; selected
/// fills walnut with on-accent text. One line, never wraps.
class StaffFilterChips extends StatelessWidget {
  const StaffFilterChips({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelect,
    this.trailing,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  /// Extra chip rendered after [options] (e.g. «المنتهى» on E-01).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _FilterChip(
              label: options[i],
              selected: i == selectedIndex,
              onTap: () => onSelect(i),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// عدد الشريحة. الصفر معناه مفيش عدّاد خالص — الشريحة بتفضل باسمها بس،
  /// لأن «٠» لوحدها على مقاس صغير بتتقري نقطة. والباقي بيتحط في خانة
  /// صغيرة عشان الرقم يبان رقم مش علامة ترقيم.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final n = count ?? 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.staffCard,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.staffBorder,
          ),
          borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: selected ? t.filterChipSelected : t.filterChip,
              maxLines: 1,
            ),
            if (n > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : AppColors.staffQuiet,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  formatCountAr(n),
                  style: t.s(
                    11,
                    FontWeight.w700,
                    selected ? AppColors.staffOnAccent : AppColors.heading,
                  ),
                  maxLines: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Single selectable chip for custom rows (same metrics as [_FilterChip]).
class StaffChip extends StatelessWidget {
  const StaffChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// عدّاد صغير جنب الاسم. الصفر = مفيش عدّاد.
  final int? count;

  @override
  Widget build(BuildContext context) => _FilterChip(
        label: label,
        selected: selected,
        onTap: onTap,
        count: count,
      );
}

// ---------------------------------------------------------------------------
// Filter bar (component 12)
// ---------------------------------------------------------------------------

class StaffSelectField {
  const StaffSelectField({
    required this.label,
    required this.value,
    this.onTap,
  });

  /// Field name, e.g. «الحالة» (12.5 #4A3B30).
  final String label;

  /// Current value, e.g. «الكل» (11.5 #8A7C6F).
  final String value;
  final VoidCallback? onTap;
}

/// White bar, 1px #DDD5CA border, radius 10, padding 10: quiet search field
/// on top, selects row (8 gap, flex 1 each) below.
class StaffFilterBar extends StatelessWidget {
  const StaffFilterBar({
    super.key,
    this.controller,
    this.hint = 'ابحث',
    this.onChanged,
    this.selects = const [],
    this.trailing,
  });

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final List<StaffSelectField> selects;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SearchField(
            controller: controller,
            hint: hint,
            onChanged: onChanged,
          ),
          if (selects.isNotEmpty || trailing != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < selects.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _SelectCell(field: selects[i])),
                ],
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({this.controller, required this.hint, this.onChanged});

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border.all(color: AppColors.staffInputBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            size: 16,
            color: AppColors.staffQuietText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: StaffText.of(context).searchHint,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: StaffText.of(context).searchHint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectCell extends StatelessWidget {
  const _SelectCell({required this.field});

  final StaffSelectField field;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: field.onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.staffBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: field.label, style: StaffText.of(context).filterLabel),
                    TextSpan(text: '  ${field.value}', style: StaffText.of(context).filterValue),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 10,
              color: AppColors.staffQuietText,
            ),
          ],
        ),
      ),
    );
  }
}

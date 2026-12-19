part of 'employee_orders_screen.dart';

// ---------------------------------------------------------------------------
// الهيدر
// ---------------------------------------------------------------------------

/// هيدر بني ٥٦: «الطلبات» + عدّاد «٩ طلبات» + السطر الصغير، ومربع الإغلاق
/// على الطرف التاني، وتحته خط برتقالي ٢px زي التصميم.
class _OrdersAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _OrdersAppBar({required this.count, required this.onClose});

  final int? count;
  final VoidCallback onClose;

  @override
  Size get preferredSize => const Size.fromHeight(StaffMetrics.appBarHeight);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: StaffMetrics.appBarHeight,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        border: Border(bottom: BorderSide(color: AppColors.staffCta, width: 2)),
      ),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.x4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('الطلبات', style: StaffText.of(context).appBarTitle, maxLines: 1),
                    if (count != null) ...[
                      const SizedBox(width: AppSpace.x2),
                      _OrdersCountPill(count: count!),
                    ],
                  ],
                ),
                Text(
                  'مرتبة بالأولوية: اللي محتاج تصرّف منك فوق',
                  style: StaffText.of(context).appBarSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          StaffIconButton(
              icon: Icons.close, onTap: onClose, semanticLabel: 'إغلاق'),
        ],
      ),
    );
  }
}

/// شيب «٩ طلبات» جوه الهيدر.
class _OrdersCountPill extends StatelessWidget {
  const _OrdersCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.x2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffOnAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Text(
        '${formatNumberAr(count)} طلبات',
        style: StaffText.of(context).s(11.5, FontWeight.w600, AppColors.staffOnAccent),
        maxLines: 1,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريط التابات
// ---------------------------------------------------------------------------

/// شريط التابات التسعة: سكرول أفقي، والتاب المختار بخلفية برتقالية فاتحة
/// وخط سفلي برتقالي، والعدّاد جوه دايرة.
class _OrdersTabs extends StatelessWidget {
  const _OrdersTabs({
    required this.counts,
    required this.selected,
    required this.onSelect,
  });

  /// عدّاد كل تاب من نفس ليستة الكروت. null = لسه بيحمّل.
  final List<int>? counts;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final lateCount = counts == null ? 0 : counts![_lateTabIndex];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border(bottom: BorderSide(color: AppColors.staffBorder)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < _tabLabels.length; i++) ...[
              if (i > 0) const _TabDivider(),
              _TabItem(
                label: _tabLabels[i],
                count: counts == null ? null : counts![i],
                active: i == selected,
                showLateDot: i == _lateTabIndex && lateCount > 0,
                onTap: () => onSelect(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// فاصل رفيع بين تابين.
class _TabDivider extends StatelessWidget {
  const _TabDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: AppSpace.x4,
      color: AppColors.staffHairline,
    );
  }
}

/// تاب واحد: العدّاد الأول وبعده الاسم، والنقطة الحمرا قبل العدّاد في «متأخر».
class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.count,
    required this.active,
    required this.showLateDot,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool active;
  final bool showLateDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = active
        ? StaffText.of(context).tabActive.copyWith(fontWeight: FontWeight.w700)
        : StaffText.of(context).tab.copyWith(fontWeight: FontWeight.w500);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.x3,
          vertical: AppSpace.x2,
        ),
        decoration: BoxDecoration(
          color: active ? AppColors.staffBadgeOrangeFill : null,
          borderRadius: const BorderRadiusDirectional.vertical(
            top: Radius.circular(StaffMetrics.radiusChip),
          ),
          border: Border(
            bottom: BorderSide(
              color: active ? AppColors.staffCta : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          children: [
            if (showLateDot) ...[
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.staffBadText,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpace.x1),
            ],
            if (count != null) ...[
              _TabCountBadge(count: count!, active: active),
              const SizedBox(width: AppSpace.x1 + 2),
            ],
            Text(label, style: labelStyle, maxLines: 1),
          ],
        ),
      ),
    );
  }
}

/// عدّاد التاب: دايرة ١٨.
class _TabCountBadge extends StatelessWidget {
  const _TabCountBadge({required this.count, required this.active});

  final int count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? AppColors.staffCta : AppColors.staffQuiet,
        shape: BoxShape.circle,
      ),
      child: Text(
        formatNumberAr(count),
        style: StaffText.of(context).countBold.copyWith(
          fontSize: context.sizes.f(10.5),
          color: active ? AppColors.staffOnAccent : AppColors.staffLabel,
        ),
        maxLines: 1,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// عنوان القسم
// ---------------------------------------------------------------------------

/// نقطة + اسم القسم + عدّاد + خط رفيع بياخد باقي السطر.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.staffPlaceholderIcon,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpace.x2),
        Text(title, style: StaffText.of(context).sectionTitle, maxLines: 1),
        const SizedBox(width: AppSpace.x2),
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 7,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.staffQuiet,
            borderRadius: BorderRadius.circular(AppRadius.chip),
          ),
          child: Text(
            formatNumberAr(count),
            style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            maxLines: 1,
          ),
        ),
        const SizedBox(width: AppSpace.x3),
        const Expanded(
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.staffHairline,
          ),
        ),
      ],
    );
  }
}
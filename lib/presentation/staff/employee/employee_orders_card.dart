part of 'employee_orders_screen.dart';


// ---------------------------------------------------------------------------
// الكارت
// ---------------------------------------------------------------------------

/// كارت الطلب: شارة الحالة · الاسم · النوع ورقم الطلب + آخر حركة ·
/// شريط الفلوس · وبعده «المطلوب منك» أو السطر الهادي.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final EmployeeOrderRow order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final action = order.actionText;
    final quiet = order.quietLine;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _StatusBadge(order: order),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    Text(
                      order.customerName.isEmpty ? '—' : order.customerName,
                      style: StaffText.of(context).cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _typeLine(order),
                            style: StaffText.of(context).s(
                              12,
                              FontWeight.w400,
                              AppColors.staffQuietText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                          ),
                        ),
                        const SizedBox(width: AppSpace.x3),
                        Flexible(
                          child: Text(
                            _lastMoveLine(order),
                            style: StaffText.of(context).s(
                              12,
                              FontWeight.w400,
                              AppColors.staffQuietText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x3),
                    _MoneyStrip(order: order),
                    if (action != null) ...[
                      const SizedBox(height: AppSpace.x2),
                      _ActionBar(text: action),
                    ] else if (quiet != null) ...[
                      const SizedBox(height: AppSpace.x2),
                      _QuietLine(text: quiet, done: order.isDone),
                    ],
                  ],
                ),
              ),
              // الخط البرتقالي على حرف الكارت = الطلب محتاج تصرّف منك.
              if (action != null)
                PositionedDirectional(
                  start: AppSpace.x1,
                  top: AppSpace.x2,
                  bottom: AppSpace.x2,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: AppColors.staffCta,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ستايل شارة الحالة: النص + تلات ألوان (خلفية / نص / نقطة).
class _BadgeStyle {
  const _BadgeStyle(this.label, this.fill, this.text, this.dot);

  final String label;
  final Color fill;
  final Color text;
  final Color dot;
}

/// ألوان الشارة من جدول الحالات (قسم ٩.٤).
_BadgeStyle _badgeOf(EmployeeOrderRow order) {
  if (order.isLate) {
    return const _BadgeStyle(
      'متأخر',
      AppColors.staffBadFill,
      AppColors.staffBadText,
      AppColors.staffBadText,
    );
  }
  switch (order.status) {
    case 'submitted':
    case 'in_review':
      return const _BadgeStyle(
        'جديد',
        AppColors.staffBadgeOrangeFill,
        AppColors.staffBadgeOrangeText,
        AppColors.staffCta,
      );
    case 'awaiting_customer':
    case 'quoted':
    case 'negotiating':
    case 'verification_requested':
      return const _BadgeStyle(
        'عرض سعر',
        AppColors.staffAmberFill,
        AppColors.staffAmberText,
        AppColors.staffAmberText,
      );
    case 'awaiting_contract':
    case 'contracted':
      return const _BadgeStyle(
        'متفق عليه',
        AppColors.staffOkFill,
        AppColors.staffOkText,
        AppColors.staffOkText,
      );
    case 'in_production':
      return const _BadgeStyle(
        'في التصنيع',
        AppColors.staffBadgeOrangeFill,
        AppColors.staffBadgeOrangeText,
        AppColors.staffBadgeOrangeText,
      );
    case 'ready_for_delivery':
      return const _BadgeStyle(
        'جاهز للتسليم',
        AppColors.staffOkFill,
        AppColors.staffOkText,
        AppColors.staffOkText,
      );
    case 'delivered':
      return const _BadgeStyle(
        'متسلم',
        AppColors.staffBlueChipFill,
        AppColors.staffBlueChipText,
        AppColors.staffBlueChipText,
      );
    default:
      return const _BadgeStyle(
        'خلصت',
        AppColors.staffQuiet,
        AppColors.staffLabel,
        AppColors.staffPlaceholderIcon,
      );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.order});

  final EmployeeOrderRow order;

  @override
  Widget build(BuildContext context) {
    final style = _badgeOf(order);
    return Container(
      height: 24,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.x2,
        vertical: AppSpace.x1,
      ),
      decoration: BoxDecoration(
        color: style.fill,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: style.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpace.x1),
          Text(
            style.label,
            style: StaffText.of(context).s(11, FontWeight.w600, style.text),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريط الفلوس + سطر التصرّف + السطر الهادي
// ---------------------------------------------------------------------------

TextStyle _stripLabel(BuildContext context) =>
    StaffText.of(context).s(12, FontWeight.w400, AppColors.staffLabel);
TextStyle _stripQuiet(BuildContext context) =>
    StaffText.of(context).s(12, FontWeight.w400, AppColors.staffQuietText);
TextStyle _stripAmount(BuildContext context) =>
    StaffText.of(context).s(12, FontWeight.w700, AppColors.heading);

/// شريط الفلوس — بيتغير حسب المرحلة (قسم الفلوس في تصميم الشاشة).
class _MoneyStrip extends StatelessWidget {
  const _MoneyStrip({required this.order});

  final EmployeeOrderRow order;

  @override
  Widget build(BuildContext context) {
    final phase = order.moneyPhase;
    final total = order.total;

    Widget start;
    Widget end;

    if (phase == 'budget') {
      // ميزانية العميل بس: مفيش أي مبلغ ولا «ج.م» على الكارت.
      final band = journeyBudgetAr(order.budgetBand);
      start = Text('ميزانية العميل', style: _stripLabel(context), maxLines: 1);
      end = _BandChip(text: band ?? '—');
    } else if (total == null) {
      start = Text('لسه من غير سعر', style: _stripQuiet(context), maxLines: 1);
      end = _amountLine(context, '—');
    } else if (phase == 'quote') {
      start = Text('لسه مفيش مدفوعات', style: _stripQuiet(context), maxLines: 1);
      end = _amountLine(context, formatEgpAr(total));
    } else {
      final remaining = total - order.paid;
      start = Wrap(
        spacing: AppSpace.x1 + 2,
        runSpacing: AppSpace.x1,
        children: [
          _MoneyChip(label: 'مدفوع', value: formatNumberAr(order.paid)),
          _MoneyChip(
            label: 'الباقي',
            value: remaining > 0 ? formatNumberAr(remaining) : '·',
          ),
        ],
      );
      end = _amountLine(context, formatEgpAr(total));
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      // Wrap + spaceBetween: الطرفين على سطر واحد لما يوسعوا،
      // ولو الشاشة ضيقة بينزل الطرف التاني سطر لوحده من غير ما يحصل overflow.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.x2,
        runSpacing: AppSpace.x1,
        children: [start, end],
      ),
    );
  }

  /// «الإجمالي <المبلغ>» — المبلغ جاي من formatEgpAr، يعني «ج.م» مرة واحدة.
  Widget _amountLine(BuildContext context, String amount) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'الإجمالي ', style: _stripLabel(context)),
          TextSpan(text: amount, style: _stripAmount(context)),
        ],
      ),
      textAlign: TextAlign.end,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// شيب ميزانية العميل: أقل تكلفة / متوسطة / أعلى جودة، أو «—».
class _BandChip extends StatelessWidget {
  const _BandChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffAccentChipFill,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        text,
        style: StaffText.of(context).s(11.5, FontWeight.w600, AppColors.primary),
        maxLines: 1,
      ),
    );
  }
}

/// شيب «مدفوع ١٨٬٦٠٠» / «الباقي ٢٧٬٩٠٠» — من غير «ج.م»،
/// لأن «ج.م» بتظهر مرة واحدة على الإجمالي في نفس الشريط.
class _MoneyChip extends StatelessWidget {
  const _MoneyChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.x2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(11, FontWeight.w400, AppColors.staffLabel),
            maxLines: 1,
          ),
          const SizedBox(width: AppSpace.x1),
          Text(
            value,
            style: StaffText.of(context).s(11.5, FontWeight.w700, AppColors.heading),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// «المطلوب منك: …» — شريط برتقالي فاتح وسهم على الطرف التاني.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffBadgeOrangeFill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'المطلوب منك: $text',
              style: StaffText.of(context).s(12, FontWeight.w700, AppColors.primary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
            ),
          ),
          const SizedBox(width: AppSpace.x1),
          // في RTL الأيقونة بتتعكس، فـ chevron_right هي اللي بتطلع سهم
          // على الطرف التاني زي التصميم.
          const Icon(
            Icons.chevron_right,
            size: 16,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

/// السطر الهادي لما مفيش تصرّف: أيقونة ١٣ + جملة واحدة.
class _QuietLine extends StatelessWidget {
  const _QuietLine({required this.text, required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check : Icons.schedule,
            size: 13,
            color: AppColors.staffQuietText,
          ),
          const SizedBox(width: AppSpace.x1 + 2),
          Expanded(
            child: Text(
              text,
              style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}
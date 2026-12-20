part of 'employee_order_detail_screen.dart';

// ---------------------------------------------------------------------------
// شريط الفلوس + الأزرار الثابتة تحت
// ---------------------------------------------------------------------------

class _OrderBottomBar extends ConsumerWidget {
  const _OrderBottomBar({
    required this.orderId,
    required this.data,
    required this.onReject,
  });

  final String orderId;
  final OrderUnitsData data;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = _primaryLabel(data.status);
    final target = _primaryTarget(data.status, orderId);
    final opensQuote = _quoteStatuses.contains(data.status);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: AppColors.page,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.x4,
            AppSpace.x3,
            AppSpace.x4,
            AppSpace.x3,
          ),
          child: _MoneyBar(data: data, phase: _phaseOf(data)),
        ),
        if (label != null && (opensQuote || target != null))
          Container(
            decoration: const BoxDecoration(
              color: AppColors.staffCard,
              border: Border(top: BorderSide(color: AppColors.staffBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.x4),
                child: StaffButtonRow(
                  children: [
                    StaffButton(
                      label: 'رجع للمراجعة بسبب',
                      kind: StaffButtonKind.secondary,
                      onPressed: onReject,
                    ),
                    _AccentButton(
                      label: label,
                      onPressed: opensQuote
                          ? () => openOrderCurrentQuote(context, ref, orderId)
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => target!),
                              ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MoneyBar extends StatelessWidget {
  const _MoneyBar({required this.data, required this.phase});

  final OrderUnitsData data;
  final _MoneyPhase phase;

  @override
  Widget build(BuildContext context) {
    final wide = StaffBreakpoints.of(context) != StaffBreakpoint.compact;
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _title(),
          style: StaffText.of(context).s(13, FontWeight.w700, AppColors.staffOnAccent),
        ),
        const SizedBox(height: 2),
        Text(
          _caption(),
          style: StaffText.of(context).s(
            10.5,
            FontWeight.w400,
            AppColors.staffAppBarSubtitle,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.x4,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AppColors.cameraSurface,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: wide
          ? Row(
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: AppSpace.x4),
                _value(context),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                titleBlock,
                const SizedBox(height: AppSpace.x3),
                Align(alignment: AlignmentDirectional.centerStart, child: _value(context)),
              ],
            ),
    );
  }

  String _title() => switch (phase) {
        _MoneyPhase.budget =>
          data.budgetBand == null ? 'إجمالي الطلب' : 'ميزانية العميل',
        _MoneyPhase.quote => 'عرض السعر',
        _MoneyPhase.agreed => 'عرض السعر المعتمد',
      };

  String _caption() {
    if (phase == _MoneyPhase.agreed) {
      return data.signedAtIso == null
          ? 'المدفوع والباقي بيظهروا بعد توقيع العقد'
          : 'العقد موقّع — الأسعار مقفولة';
    }
    if (phase == _MoneyPhase.budget && data.budgetBand != null) {
      return 'الطلب لسه في مرحلة المراجعة، مفيش أي مبالغ';
    }
    return 'المدفوع والباقي بيظهروا بعد توقيع العقد';
  }

  Widget _value(BuildContext context) {
    if (phase == _MoneyPhase.agreed) {
      final total = data.quoteTotal;
      final paid = data.paid;
      final hasTotal = total != null && total > 0;
      final remaining = hasTotal ? total - paid : null;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MoneyColumn(
            label: 'الإجمالي',
            value: hasTotal ? formatEgpAr(total) : '—',
          ),
          const _MoneyDivider(),
          _MoneyColumn(
            label: 'اتدفع',
            value: paid > 0 ? formatEgpAr(paid) : '—',
          ),
          const _MoneyDivider(),
          _MoneyColumn(
            label: 'الباقي',
            value: remaining == null
                ? '—'
                : remaining <= 0
                    ? '·'
                    : formatEgpAr(remaining),
            tint: remaining != null && remaining > 0,
          ),
        ],
      );
    }

    if (phase == _MoneyPhase.budget && data.budgetBand != null) {
      return Text(
        journeyBudgetAr(data.budgetBand) ?? '—',
        style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffOnAccent),
      );
    }

    final total = data.quoteTotal;
    final hasTotal = total != null && total > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          hasTotal ? formatEgpAr(total) : '—',
          style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffOnAccent),
        ),
        if (!hasTotal) ...[
          const SizedBox(width: AppSpace.x2),
          const _NoPricePill(),
        ],
      ],
    );
  }
}

class _MoneyColumn extends StatelessWidget {
  const _MoneyColumn({
    required this.label,
    required this.value,
    this.tint = false,
  });

  final String label;
  final String value;
  final bool tint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: StaffText.of(context).s(
            10.5,
            FontWeight.w400,
            AppColors.staffAppBarSubtitle,
          ),
          maxLines: 1,
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: StaffText.of(context).s(
            15,
            FontWeight.w700,
            tint ? _cta : AppColors.staffOnAccent,
          ),
          maxLines: 1,
        ),
      ],
    );
  }
}

class _MoneyDivider extends StatelessWidget {
  const _MoneyDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: AppSpace.x3),
      color: const Color(0x33F6EEE0),
    );
  }
}

// ---------------------------------------------------------------------------
// قطع صغيرة مشتركة
// ---------------------------------------------------------------------------

class _NadaPill extends StatelessWidget {
  const _NadaPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.staffAmberFill,
        border: Border.all(color: AppColors.staffAmberBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Text(
        'ناقص',
        style: StaffText.of(context).s(10, FontWeight.w600, AppColors.staffAmberText),
        maxLines: 1,
      ),
    );
  }
}

class _NoPricePill extends StatelessWidget {
  const _NoPricePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.staffAmberFill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'لسه من غير سعر',
        style: StaffText.of(context).s(10.5, FontWeight.w600, AppColors.staffAmberText),
        maxLines: 1,
      ),
    );
  }
}

/// القيمة الناقصة: «—» وجنبها «ناقص» — مفيش صفر ومفيش تخمين.
class _MissingValue extends StatelessWidget {
  const _MissingValue({this.withPill = true});

  final bool withPill;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('—', style: StaffText.of(context).cardValueBold),
        if (withPill) ...[
          const SizedBox(width: 6),
          const _NadaPill(),
        ],
      ],
    );
  }
}

/// زرار أساسي برتقالي بنفس مقاسات StaffButton.
/// لما يتضاف StaffButtonKind.accent في staff_controls.dart امسحه واستخدمه.
class _AccentButton extends StatelessWidget {
  const _AccentButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      height: StaffMetrics.buttonHeight,
      child: Material(
        color: enabled ? _cta : AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.x4),
            child: Center(
              child: Text(
                label,
                style: StaffText.of(context).s(
                  14,
                  FontWeight.w700,
                  enabled
                      ? AppColors.staffOnAccent
                      : AppColors.staffPlaceholderIcon,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
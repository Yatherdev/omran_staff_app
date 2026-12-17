part of 'employee_order_detail_screen.dart';


// ---------------------------------------------------------------------------
// «الوحدات»
// ---------------------------------------------------------------------------

class _UnitsSection extends StatelessWidget {
  const _UnitsSection({required this.data, required this.orderId});

  final OrderUnitsData data;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final phase = _phaseOf(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('الوحدات', style: StaffText.of(context).sectionTitle),
            const SizedBox(width: AppSpace.x2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.staffQuiet,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${formatNumberAr(data.units.length)} وحدات · '
                '${formatNumberAr(data.photoTotal)} صور',
                style: StaffText.of(context).sectionQualifier,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: AppSpace.x3),
            Expanded(
              child: Container(height: 1, color: AppColors.staffBorder),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.x3),
        for (var i = 0; i < data.units.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpace.x3),
          _UnitCard(
            number: i + 1,
            unit: data.units[i],
            showPrice: phase == _MoneyPhase.agreed,
            orderId: orderId,
          ),
        ],
      ],
    );
  }
}

class _UnitCard extends StatelessWidget {
  const _UnitCard({
    required this.number,
    required this.unit,
    required this.showPrice,
    required this.orderId,
  });

  final int number;
  final OrderUnitData unit;
  final bool showPrice;
  final String orderId;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              EmployeeUnitScreen(orderId: orderId, unitId: unit.id),
        ),
      ),
      child: _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
        border: Border.all(color: AppColors.staffBorder),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _UnitHeaderBand(
                  number: number,
                  unit: unit,
                  showPrice: showPrice,
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _UnitPhotos(unit: unit),
                      const SizedBox(height: AppSpace.x3),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _UnitSpecBox(
                                label: 'المقاس (سم)',
                                value: unit.sizeText,
                                ltr: true,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x2),
                            Expanded(
                              child: _UnitSpecBox(
                                label: 'الخامة',
                                value: unit.materialText,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x2),
                            Expanded(
                              child: _UnitSpecBox(
                                label: 'اللون',
                                value: unit.colorText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.x3),
                      const _DashedDivider(),
                      const SizedBox(height: AppSpace.x2),
                      _UnitNotes(notes: unit.notes),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 3,
            child: const ColoredBox(color: _cta),
          ),
        ],
      ),
    );
  }
}

class _UnitHeaderBand extends StatelessWidget {
  const _UnitHeaderBand({
    required this.number,
    required this.unit,
    required this.showPrice,
  });

  final int number;
  final OrderUnitData unit;
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.staffQuiet,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
      child: Row(
        children: [
          _UnitNumberBadge(number: number),
          const SizedBox(width: 10),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    unit.name.trim().isEmpty ? '—' : unit.name,
                    style: StaffText.of(context).cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpace.x2),
                _PhotoCountChip(count: unit.photoCount),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.x2),
          _UnitPriceLine(unit: unit, showPrice: showPrice),
        ],
      ),
    );
  }
}

class _UnitNumberBadge extends StatelessWidget {
  const _UnitNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: _cta, shape: BoxShape.circle),
      child: Text(
        formatNumberAr(number),
        style: StaffText.of(context).s(12, FontWeight.w700, AppColors.staffOnAccent),
      ),
    );
  }
}

class _PhotoCountChip extends StatelessWidget {
  const _PhotoCountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.staffHairline,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${formatNumberAr(count)} صور',
        style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
        maxLines: 1,
      ),
    );
  }
}

class _UnitPriceLine extends StatelessWidget {
  const _UnitPriceLine({required this.unit, required this.showPrice});

  final OrderUnitData unit;

  /// سعر الوحدة بيظهر بس في المرحلة المتفق عليها (§5.6).
  final bool showPrice;

  @override
  Widget build(BuildContext context) {
    final price = showPrice ? unit.price : null;
    final hasPrice = price != null && price > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'سعر الوحدة',
          style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
        ),
        const SizedBox(width: 6),
        if (hasPrice)
          Text(
            formatEgpAr(price),
            style: StaffText.of(context).s(12.5, FontWeight.w700, AppColors.heading),
          )
        else ...[
          Text('—', style: StaffText.of(context).cardValueBold),
          const SizedBox(width: 6),
          const _NoPricePill(),
        ],
      ],
    );
  }
}

class _UnitPhotos extends StatelessWidget {
  const _UnitPhotos({required this.unit});

  final OrderUnitData unit;

  @override
  Widget build(BuildContext context) {
    if (unit.photoPaths.isEmpty) {
      return SizedBox(
        height: 96,
        child: StaffPhotoSlot(
          dashed: true,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.photo_camera_outlined,
                  size: 22,
                  color: AppColors.staffPlaceholderIcon,
                ),
                const SizedBox(height: 6),
                Text(
                  'مفيش صور للوحدة دي',
                  style: StaffText.of(context).s(
                    10.5,
                    FontWeight.w400,
                    AppColors.staffQuietText,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StaffRemotePhotoGrid(
          paths: unit.photoPaths,
          bucket: 'request-media',
          crossAxisCount: 4,
          gap: AppSpace.x2,
        ),
        if (unit.unlinkedPhotoCount > 0) ...[
          const SizedBox(height: 6),
          Text(
            '${formatNumberAr(unit.unlinkedPhotoCount)} صورة بدون وحدة',
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ],
    );
  }
}

class _UnitSpecBox extends StatelessWidget {
  const _UnitSpecBox({
    required this.label,
    required this.value,
    this.ltr = false,
  });

  final String label;
  final String value;

  /// المقاس بيتعرض LTR عشان الـ× ما يقلبش الترتيب.
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final text = value.trim();
    final style = StaffText.of(context).s(12.5, FontWeight.w700, AppColors.staffBodyStrong);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border.all(color: AppColors.staffHairline),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          if (text.isEmpty)
            const _MissingValue()
          else if (ltr)
            StaffLtr(child: Text(text, style: style, maxLines: 2))
          else
            Text(
              text,
              style: style,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

class _UnitNotes extends StatelessWidget {
  const _UnitNotes({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final text = notes.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ملاحظات الوحدة',
          style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
        ),
        const SizedBox(width: AppSpace.x3),
        Expanded(
          child: Text(
            text.isEmpty ? '—' : text,
            style: StaffText.of(context).s(
              11.5,
              FontWeight.w400,
              AppColors.staffBodyStrong,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

/// فاصل منقّط بين المواصفات وملاحظات الوحدة (زي التصميم).
class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 8).floor();
        return Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.x1),
              Container(width: 4, height: 1, color: AppColors.staffDashBorder),
            ],
          ],
        );
      },
    );
  }
}
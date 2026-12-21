part of 'employee_unit_screen.dart';

/// الهيدر الفاتح: رجوع + اسم الوحدة + شارة الحالة + عدّاد الصور + سطر العميل.
class _UnitHeader extends StatelessWidget {
  const _UnitHeader({required this.unit});

  /// null وقت التحميل والخطأ — الهيدر بيفضل بنفس طوله.
  final EmployeeUnit? unit;

  @override
  Widget build(BuildContext context) {
    final unit = this.unit;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.page,
        border: Border(bottom: BorderSide(color: AppColors.staffBorder)),
      ),
      child: _BodyAligned(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StaffIconButton(
                  icon: Icons.chevron_right,
                  color: AppColors.heading,
                  fill: AppColors.staffCard,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: AppSpace.x2),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          unit?.name ?? '',
                          style: StaffText.of(context).s(
                            17,
                            FontWeight.w700,
                            AppColors.heading,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (unit != null) ...[
                        const SizedBox(width: AppSpace.x2),
                        _OrderStatusBadge(status: unit.status),
                      ],
                    ],
                  ),
                ),
                if (unit != null) ...[
                  const SizedBox(width: AppSpace.x2),
                  _PhotoCountChip(count: unit.photoPaths.length),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            if (unit == null)
              const SizedBox(height: 15)
            else
              _CustomerLine(unit: unit),
          ],
        ),
      ),
    );
  }
}

/// «العميل: <الاسم> · طلب رقم <الرقم>» — الناقص «—» وجنبه «ناقص».
class _CustomerLine extends StatelessWidget {
  const _CustomerLine({required this.unit});

  final EmployeeUnit unit;

  @override
  Widget build(BuildContext context) {
    final style = StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText);
    final nameMissing = unit.customerName.isEmpty;
    final numberMissing = unit.orderNumber.isEmpty;
    return Wrap(
      alignment: WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.x1,
      runSpacing: AppSpace.x1,
      children: [
        Text(
          nameMissing ? 'العميل: —' : 'العميل: ${unit.customerName}',
          style: style,
        ),
        if (nameMissing) const _NadaPill(label: 'ناقص'),
        Text('·', style: style),
        Text(
          numberMissing
              ? 'طلب رقم —'
              : 'طلب رقم ${ltrIsolate(toArabicDigits(unit.orderNumber))}',
          style: style,
        ),
        if (numberMissing) const _NadaPill(label: 'ناقص'),
      ],
    );
  }
}

/// شريط سفلي ثابت: «تعديل المواصفات» ثانوي + «عرض سعر الوحدة» أساسي.
class _UnitBottomBar extends ConsumerWidget {
  const _UnitBottomBar({required this.orderId, required this.unitId});

  final String orderId;

  /// request_rooms.id
  final String unitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        border: Border(top: BorderSide(color: AppColors.staffBorder)),
      ),
      child: SafeArea(
        top: false,
        child: _BodyAligned(
          child: StaffButtonRow(
            children: [
              // تعديل المقاسات بيمشي على staff_update_unit في القاعدة.
              StaffButton(
                label: 'تعديل المواصفات',
                kind: StaffButtonKind.secondary,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EmployeeUnitSpecsScreen(
                      orderId: orderId,
                      unitId: unitId,
                    ),
                  ),
                ),
              ),
              StaffButton(
                label: 'عرض سعر الوحدة',
                icon: Icons.receipt_long,
                kind: StaffButtonKind.primary,
                onPressed: () => openOrderCurrentQuote(context, ref, orderId),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بيلفّ أي محتوى بنفس عرض وهومش StaffBody، عشان الهيدر والشريط السفلي
/// يفضلوا متطابقين مع جسم الشاشة على التابلت.
///
/// `heightFactor: 1` مهمة: من غيرها الـAlign بياخد أطول ارتفاع متاح. جوه
/// bottomNavigationBar ده معناه إن الشريط ياخد الشاشة كلها والجسم يبقى ارتفاعه
/// صفر — الشاشة تطلع فاضية (اتصلح ٢١/١٢/٢٠٢٦).
class _BodyAligned extends StatelessWidget {
  const _BodyAligned({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bp = StaffBreakpoints.of(context);
    return Align(
      alignment: AlignmentDirectional.center,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: StaffMetrics.contentList),
        child: Padding(
          padding: StaffMetrics.bodyPadding(bp),
          child: child,
        ),
      ),
    );
  }
}

/// شبكة صور الوحدة: أول صورتين جنب بعض ٣:٢، والباقي بعرض كامل (§11.3.1).
class _UnitPhotoGrid extends StatelessWidget {
  const _UnitPhotoGrid({required this.paths});

  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      Row(
        children: [
          Expanded(child: _UnitPhotoTile(paths: paths, index: 0)),
          if (paths.length > 1) ...[
            const SizedBox(width: _photoGap),
            Expanded(child: _UnitPhotoTile(paths: paths, index: 1)),
          ],
        ],
      ),
    ];
    for (var i = 2; i < paths.length; i++) {
      rows.add(
        Padding(
          padding: const EdgeInsetsDirectional.only(top: _photoGap),
          child: _UnitPhotoTile(paths: paths, index: i),
        ),
      );
    }
    return Column(children: rows);
  }
}
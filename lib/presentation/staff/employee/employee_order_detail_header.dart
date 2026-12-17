part of 'employee_order_detail_screen.dart';


// ---------------------------------------------------------------------------
// الهيدر الداكن
// ---------------------------------------------------------------------------

class _OrderHeader extends StatelessWidget {
  const _OrderHeader({required this.data, required this.onClose});

  final OrderUnitsData? data;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final name = data?.customerName.trim() ?? '';
    final phone = data?.phone.trim() ?? '';
    final area = data?.area.trim() ?? '';
    final orderNumber = data?.orderNumber.trim() ?? '';

    return Container(
      color: AppColors.cameraSurface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.x4,
            AppSpace.x2,
            AppSpace.x4,
            AppSpace.x3,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('الطلبات', style: StaffText.of(context).appBarTitle),
                  const SizedBox(width: AppSpace.x2),
                  _HeaderBadge(
                    label: data == null ? '—' : _badgeLabel(data!.status),
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Container(
                    width: 1,
                    height: 14,
                    color: const Color(0x40F6EEE0),
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Flexible(
                    child: Text(
                      'رقم الطلب ${orderNumber.isEmpty ? '—' : ltrIsolate(orderNumber)}',
                      style: StaffText.of(context).appBarSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Spacer(),
                  StaffIconButton(
                    icon: Icons.close,
                    onTap: onClose,
                    fill: const Color(0x1AF6EEE0),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CustomerAvatar(name: name),
                  const SizedBox(width: AppSpace.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? '—' : name,
                          style: StaffText.of(context).s(
                            17,
                            FontWeight.w700,
                            AppColors.staffOnAccent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.call_outlined,
                              size: 13,
                              color: AppColors.staffAppBarSubtitle,
                            ),
                            const SizedBox(width: 4),
                            StaffLtr(
                              child: Text(
                                phone.isEmpty ? '—' : toArabicDigits(phone),
                                style: StaffText.of(context).appBarSubtitle,
                                maxLines: 1,
                              ),
                            ),
                            const SizedBox(width: AppSpace.x3),
                            const Icon(
                              Icons.place_outlined,
                              size: 13,
                              color: AppColors.staffAppBarSubtitle,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                area.isEmpty ? 'العنوان —' : area,
                                style: StaffText.of(context).appBarSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (area.isEmpty) ...[
                              const SizedBox(width: 6),
                              const _NadaPill(),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.x3),
                  _ArrivalBox(submittedAtIso: data?.submittedAtIso),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: _cta,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffOnAccent),
        maxLines: 1,
      ),
    );
  }
}

class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: Text(
        name.isEmpty ? '؟' : name.substring(0, 1),
        style: StaffText.of(context).s(17, FontWeight.w700, AppColors.staffOnAccent),
      ),
    );
  }
}

class _ArrivalBox extends StatelessWidget {
  const _ArrivalBox({required this.submittedAtIso});

  final String? submittedAtIso;

  @override
  Widget build(BuildContext context) {
    final time = formatTimeAr(submittedAtIso);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x33F6EEE0)),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'وقت وصول الطلب',
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffAppBarSubtitle),
          ),
          const SizedBox(height: 2),
          Text(
            time.isEmpty ? '—' : time,
            style: StaffText.of(context).s(15, FontWeight.w700, AppColors.staffOnAccent),
          ),
          const SizedBox(height: 2),
          Text(
            'من تطبيق العميل',
            style: StaffText.of(context).s(10.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// «بيانات الطلب»
// ---------------------------------------------------------------------------

class _OrderDataCard extends StatelessWidget {
  const _OrderDataCard({required this.data});

  final OrderUnitsData data;

  @override
  Widget build(BuildContext context) {
    final type = data.categoryName.trim();
    final area = data.areaText.trim();
    final generalType = [
      if (type.isNotEmpty) type,
      if (area.isNotEmpty) area,
    ].join(' · ');
    final budget = journeyBudgetAr(data.budgetBand);
    final signed = formatDateAr(data.signedAtIso);

    return Container(
      padding: const EdgeInsets.all(AppSpace.x4),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: _cta,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text('بيانات الطلب', style: StaffText.of(context).cardTitle),
            ],
          ),
          const SizedBox(height: AppSpace.x1),
          _KeyValueRow(
            label: 'النوع العام',
            value: generalType.isEmpty ? null : generalType,
            withPill: false,
          ),
          _KeyValueRow(label: 'الميزانية', value: budget),
          _KeyValueRow(
            label: 'حالة العقد',
            value: signed.isEmpty ? 'لسه من غير عقد' : 'اتعقد $signed',
            isLast: true,
          ),
          const SizedBox(height: AppSpace.x3),
          _CustomerNotesBox(notes: data.notes),
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.withPill = true,
    this.isLast = false,
  });

  final String label;

  /// null = القيمة مش موجودة → «—» وجنبها «ناقص».
  final String? value;
  final bool withPill;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = value;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(
          bottom: isLast
              ? BorderSide.none
              : const BorderSide(color: AppColors.staffHairline),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: StaffText.of(context).cardKey),
          const SizedBox(width: AppSpace.x5),
          Flexible(
            child: text == null
                ? _MissingValue(withPill: withPill)
                : Text(
                    text,
                    style: StaffText.of(context).cardValueBold,
                    textAlign: TextAlign.start,
                  ),
          ),
        ],
      ),
    );
  }
}

class _CustomerNotesBox extends StatelessWidget {
  const _CustomerNotesBox({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final text = notes.trim();
    return Container(
      padding: const EdgeInsets.all(AppSpace.x3),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border.all(color: AppColors.staffHairline),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.subject, size: 15, color: AppColors.staffLabel),
              const SizedBox(width: 6),
              Text(
                'ملاحظات العميل',
                style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text.isEmpty ? 'مفيش ملاحظات' : text,
            style: StaffText.of(context).s(
              12.5,
              FontWeight.w400,
              AppColors.staffBodyStrong,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}
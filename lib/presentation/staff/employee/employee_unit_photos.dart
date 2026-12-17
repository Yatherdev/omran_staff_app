part of 'employee_unit_screen.dart';


/// صورة واحدة: رقمها فوق عند البداية، وزر «تكبير» تحت عند البداية.
class _UnitPhotoTile extends ConsumerWidget {
  const _UnitPhotoTile({required this.paths, required this.index});

  final List<String> paths;
  final int index;

  void _openViewer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StaffPhotoViewerScreen(
          paths: paths,
          bucket: 'request-media',
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedUrl = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', paths[index])),
    );
    return AspectRatio(
      aspectRatio: 3 / 2,
      child: GestureDetector(
        onTap: () => _openViewer(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
          child: Stack(
            fit: StackFit.expand,
            children: [
              signedUrl.when(
                data: (url) => AppImage(url: url, memCacheWidth: 600),
                loading: () => const ColoredBox(color: AppColors.staffQuiet),
                error: (_, __) => const ColoredBox(
                  color: AppColors.staffQuiet,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 18,
                      color: AppColors.staffPlaceholderIcon,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: AppSpace.x2,
                start: AppSpace.x2,
                child: _PhotoNumberBadge(number: index + 1),
              ),
              PositionedDirectional(
                bottom: AppSpace.x2,
                start: AppSpace.x2,
                child: _ZoomPill(onTap: () => _openViewer(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// دايرة بيضا ٢٢ فيها رقم الصورة.
class _PhotoNumberBadge extends StatelessWidget {
  const _PhotoNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.staffCard,
        shape: BoxShape.circle,
      ),
      child: Text(
        formatNumberAr(number),
        style: StaffText.of(context).s(12, FontWeight.w700, AppColors.heading),
      ),
    );
  }
}

/// شريحة «تكبير» اللي بتفتح الصورة على الشاشة الكاملة.
class _ZoomPill extends StatelessWidget {
  const _ZoomPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: AppColors.staffCard.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.zoom_out_map,
              size: 13,
              color: AppColors.heading,
            ),
            const SizedBox(width: 4),
            Text(
              'تكبير',
              style: StaffText.of(context).s(10.5, FontWeight.w600, AppColors.heading),
            ),
          ],
        ),
      ),
    );
  }
}

/// صف مواصفة: الاسم عند البداية والقيمة عند النهاية، وخط فاصل بين الصفوف.
class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.value,
    this.isLast = false,
    this.ltr = false,
    this.pill = 'ناقص',
    this.bold = false,
  });

  final String label;
  final String value;
  final bool isLast;
  final bool ltr;

  /// شريحة القيمة الناقصة — «ناقص» أو «لسه من غير سعر».
  final String pill;
  final bool bold;

  @override
  Widget build(BuildContext context) {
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
          Flexible(
            child: Text(
              label,
              style: StaffText.of(context).cardKey,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: _ValueOrMissing(
              value: value,
              pill: pill,
              bold: bold,
              ltr: ltr,
            ),
          ),
        ],
      ),
    );
  }
}

/// القيمة لو موجودة، أو «—» وجنبها شريحة صغيرة لو ناقصة (§1.6).
class _ValueOrMissing extends StatelessWidget {
  const _ValueOrMissing({
    required this.value,
    this.pill = 'ناقص',
    this.bold = false,
    this.ltr = false,
  });

  final String? value;
  final String pill;
  final bool bold;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final text = value ?? '';
    final missing = text.isEmpty;
    final valueText = Text(
      missing ? '—' : text,
      style: bold ? StaffText.of(context).cardValueBold : StaffText.of(context).cardValue,
      textAlign: TextAlign.end,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: ltr ? StaffLtr(child: valueText) : valueText),
        if (missing) ...[
          const SizedBox(width: 6),
          _NadaPill(label: pill),
        ],
      ],
    );
  }
}

/// شريحة «ناقص» / «لسه من غير سعر».
class _NadaPill extends StatelessWidget {
  const _NadaPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffBadgeOrangeFill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Text(
        label,
        style: StaffText.of(context).s(
          10.5,
          FontWeight.w600,
          AppColors.staffBadgeOrangeText,
        ),
      ),
    );
  }
}

/// صندوق ملاحظة: عنوان صغير فوق والنص تحته.
class _NoteBox extends StatelessWidget {
  const _NoteBox({
    required this.label,
    required this.child,
    this.rule = false,
  });

  final String label;
  final Widget child;

  /// شريط برتقالي ٣px على حرف البداية — لملاحظات العميل بس.
  final bool rule;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rule) Container(width: 3, color: AppColors.staffCta),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: StaffText.of(context).s(
                        11.5,
                        FontWeight.w400,
                        AppColors.staffQuietText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    child,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شارة حالة الطلب: نقطة + تسمية، بلون §9.4.
class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final tone = _badgeTone(status);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusStatusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: tone.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            _badgeLabel(status),
            style: StaffText.of(context).statusChip.copyWith(color: tone.text),
          ),
        ],
      ),
    );
  }
}

/// تسمية الشارة من جدول §9.4.
String _badgeLabel(String status) => switch (status) {
      'submitted' || 'in_review' => 'طلب جديد',
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        'عرض سعر',
      'awaiting_contract' || 'contracted' => 'متفق عليه',
      'in_production' => 'في التصنيع',
      'ready_for_delivery' => 'جاهز للتسليم',
      'delivered' => 'متسلم',
      _ => 'خلصت',
    };

/// ألوان الشارة (تعبئة / نص / نقطة) من جدول §9.4.
({Color fill, Color text, Color dot}) _badgeTone(String status) =>
    switch (status) {
      'submitted' || 'in_review' => (
          fill: AppColors.staffBadgeOrangeFill,
          text: AppColors.staffBadgeOrangeText,
          dot: AppColors.staffCta,
        ),
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        (
          fill: AppColors.staffAmberFill,
          text: AppColors.staffAmberText,
          dot: AppColors.staffAmberText,
        ),
      'awaiting_contract' || 'contracted' => (
          fill: AppColors.staffOkFill,
          text: AppColors.staffOkText,
          dot: AppColors.staffOkText,
        ),
      'in_production' => (
          fill: AppColors.staffBadgeOrangeFill,
          text: AppColors.staffBadgeOrangeText,
          dot: AppColors.staffBadgeOrangeText,
        ),
      'ready_for_delivery' => (
          fill: AppColors.staffOkFill,
          text: AppColors.staffOkText,
          dot: AppColors.staffOkText,
        ),
      'delivered' => (
          fill: AppColors.staffBlueChipFill,
          text: AppColors.staffBlueChipText,
          dot: AppColors.staffBlueChipText,
        ),
      _ => (
          fill: AppColors.staffQuiet,
          text: AppColors.staffLabel,
          dot: AppColors.staffPlaceholderIcon,
        ),
    };

/// شريحة عدد الصور في الهيدر.
class _PhotoCountChip extends StatelessWidget {
  const _PhotoCountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _photosChipAr(count),
            style: StaffText.of(context).s(11.5, FontWeight.w600, AppColors.staffLabel),
          ),
          const SizedBox(width: 5),
          const Icon(
            Icons.photo_library_outlined,
            size: 13,
            color: AppColors.staffLabel,
          ),
        ],
      ),
    );
  }
}

/// «٣ صور» / «صورتين» / «صورة واحدة» / «مفيش صور».
String _photosChipAr(int count) => switch (count) {
      0 => 'مفيش صور',
      1 => 'صورة واحدة',
      2 => 'صورتين',
      _ => '${formatNumberAr(count)} صور',
    };

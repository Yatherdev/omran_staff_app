part of 'employee_photo_notes_screen.dart';


// ---------------------------------------------------------------------------
// ٤) أجزاء الشاشة
// ---------------------------------------------------------------------------

/// هيدر فاتح: رجوع + اسم الوحدة + شارة الحالة + شارة عدد الصور (§12.3).
class _PinsHeader extends StatelessWidget {
  const _PinsHeader({
    required this.unitName,
    required this.status,
    required this.photoCount,
    required this.onBack,
  });

  final String unitName;
  final String status;
  final int? photoCount;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StaffIconButton(
          icon: Icons.chevron_right,
          onTap: onBack,
          color: AppColors.heading,
          fill: AppColors.staffCard,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            unitName,
            style: StaffText.of(context).s(17, FontWeight.w700, AppColors.heading),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        _StatusBadge(status: status),
        const Spacer(),
        if (photoCount != null) _PhotoCountChip(count: photoCount!),
      ],
    );
  }
}

/// شارة حالة الطلب — نفس توزيع §9.4، والدبوس البرتقالي في آخر الشارة.
///
/// TODO: becomes a shared OrderStatusBadge in staff_data_display.dart instead of per-screen copies.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (fill, textColor, dotColor) = switch (status) {
      'submitted' || 'in_review' || 'in_production' => (
          AppColors.staffBadgeOrangeFill,
          AppColors.staffBadgeOrangeText,
          AppColors.staffCta,
        ),
      'awaiting_customer' ||
      'quoted' ||
      'negotiating' ||
      'verification_requested' =>
        (AppColors.staffAmberFill, AppColors.staffAmberText, AppColors.staffAmberText),
      'awaiting_contract' || 'contracted' || 'ready_for_delivery' =>
        (AppColors.staffOkFill, AppColors.staffOkText, AppColors.staffOkText),
      'delivered' =>
        (AppColors.staffBlueChipFill, AppColors.staffBlueChipText, AppColors.staffBlueChipText),
      _ => (AppColors.staffQuiet, AppColors.staffLabel, AppColors.staffPlaceholderIcon),
    };
    // «قيد المعاينة» على شاشة الدبابيس مش «قيد المراجعة» (§12.3).
    final label = status == 'in_review' ? 'قيد المعاينة' : requestStatusAr(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(11, FontWeight.w600, textColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: 6),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}

/// شارة «٤ صور» في الطرف المقابل للهيدر.
class _PhotoCountChip extends StatelessWidget {
  const _PhotoCountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.staffBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.image_outlined, size: 14, color: AppColors.staffLabel),
          const SizedBox(width: 4),
          Text(
            '${formatCountAr(count)} صور',
            style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// الصورة نفسها + الدبابيس فوقيها + زرار «أضف دبوس +».
class _PhotoWithPins extends StatefulWidget {
  const _PhotoWithPins({
    required this.url,
    required this.pins,
    required this.placing,
    required this.onAddPin,
    required this.onTapPoint,
  });

  final String url;
  final List<UnitPin> pins;
  final bool placing;
  final VoidCallback onAddPin;
  final void Function(double x, double y) onTapPoint;

  @override
  State<_PhotoWithPins> createState() => _PhotoWithPinsState();
}

class _PhotoWithPinsState extends State<_PhotoWithPins> {
  /// نسبة الصورة الأصلية — ٤:٣ لحد ما الصورة تحمّل (§12.3.1).
  double _aspect = 4 / 3;
  ImageStream? _stream;
  late final ImageStreamListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = ImageStreamListener(
      (info, _) {
        final ratio = info.image.width / info.image.height;
        if (mounted && ratio > 0 && (ratio - _aspect).abs() > 0.001) {
          setState(() => _aspect = ratio);
        }
      },
      onError: (_, __) {},
    );
    _resolve();
  }

  void _resolve() {
    final stream =
        CachedNetworkImageProvider(widget.url).resolve(const ImageConfiguration());
    _stream = stream;
    stream.addListener(_listener);
  }

  @override
  void didUpdateWidget(covariant _PhotoWithPins oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _stream?.removeListener(_listener);
      _aspect = 4 / 3;
      _resolve();
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            // بره وضع التحديد الضغطة على الصورة مبتعملش حاجة (§12.3.1).
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.placing
                ? (details) {
                    final x = (details.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    final y = (details.localPosition.dy / constraints.maxHeight)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    widget.onTapPoint(x, y);
                  }
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(url: widget.url, fit: BoxFit.cover),
                // الدبابيس: AlignmentDirectional عشان تنعكس مع RTL صح.
                Positioned.fill(
                  child: IgnorePointer(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        for (var i = 0; i < widget.pins.length; i++)
                          Align(
                            alignment: AlignmentDirectional(
                              widget.pins[i].x * 2 - 1,
                              widget.pins[i].y * 2 - 1,
                            ),
                            child: PinDot(number: i + 1),
                          ),
                      ],
                    ),
                  ),
                ),
                if (widget.placing)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(StaffMetrics.radiusPhoto),
                          border: Border.all(color: AppColors.staffCta, width: 2),
                        ),
                      ),
                    ),
                  ),
                PositionedDirectional(
                  end: 12,
                  bottom: 12,
                  child: _AddPinPill(
                    placing: widget.placing,
                    onTap: widget.onAddPin,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// الزرار البرتقالي اللي على الصورة: «أضف دبوس +» / «اضغط على الصورة».
class _AddPinPill extends StatelessWidget {
  const _AddPinPill({required this.placing, required this.onTap});

  final bool placing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.staffCta,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                placing ? 'اضغط على الصورة' : 'أضف دبوس',
                style: StaffText.of(context).s(12, FontWeight.w700, AppColors.white),
                maxLines: 1,
              ),
              if (!placing) ...[
                const SizedBox(width: 4),
                const Icon(Icons.add, size: 14, color: AppColors.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// مصغّرة صورة في شريط التبديل بين صور الوحدة.
class _PhotoThumb extends ConsumerWidget {
  const _PhotoThumb({
    required this.path,
    required this.active,
    required this.onTap,
  });

  final String path;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', path)),
    );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.staffBorder,
            width: active ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: url.when(
          data: (signedUrl) => AppImage(url: signedUrl, memCacheWidth: 160),
          loading: () => const ColoredBox(color: AppColors.staffQuiet),
          error: (_, __) => const Icon(
            Icons.broken_image_outlined,
            size: 16,
            color: AppColors.staffPlaceholderIcon,
          ),
        ),
      ),
    );
  }
}

/// شارة «<n> ملاحظة داخلية» في هيدر كارت الملاحظات.
class _InternalNotesChip extends StatelessWidget {
  const _InternalNotesChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 12, color: AppColors.staffLabel),
          const SizedBox(width: 4),
          Text(
            '${formatCountAr(count)} ملاحظة داخلية',
            style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// سطر دبوس واحد في القايمة: الرقم + الملاحظة + الكاتب + الوقت.
class _PinRow extends StatelessWidget {
  const _PinRow({
    required this.number,
    required this.pin,
    required this.isLast,
  });

  final int number;
  final UnitPin pin;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final reply = pin.reply ?? '';
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: AppColors.staffHairline),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              formatCountAr(number),
              style: StaffText.of(context).s(11, FontWeight.w700, AppColors.staffOnAccent),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pin.text.isEmpty ? '—' : pin.text,
                  style: StaffText.of(context).s(12.5, FontWeight.w400,
                      AppColors.staffBodyStrong,
                      height: 1.6),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (pin.authorName.isNotEmpty)
                      Flexible(
                        child: Text(
                          pin.authorName,
                          style: StaffText.of(context).s(
                              10.5, FontWeight.w400, AppColors.staffQuietText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (pin.sent) ...[
                      if (pin.authorName.isNotEmpty) const SizedBox(width: 6),
                      Text(
                        'اتبعتت',
                        style: StaffText.of(context).s(
                            10.5, FontWeight.w600, AppColors.staffOkText),
                      ),
                    ],
                  ],
                ),
                if (reply.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Text('رد العميل: $reply', style: StaffText.of(context).noteGreen),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _pinTimeText(pin.createdAt),
            style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
          ),
        ],
      ),
    );
  }
}

/// وقت الدبوس: الساعة لو النهارده، والتاريخ لو يوم تاني، و«—» لو مش مقروء.
String _pinTimeText(DateTime? at) {
  if (at == null) return '—';
  final now = DateTime.now();
  final isToday =
      at.year == now.year && at.month == now.month && at.day == now.day;
  final iso = at.toIso8601String();
  return isToday ? formatTimeAr(iso) : formatDateAr(iso);
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../widgets/app_image.dart';
import '../staff_data_display.dart';
import '../staff_metrics.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import 'employee_repository.dart';

/// «صور المكان» — الصور اللي العميل رفعها للمكان اللي هنشتغل فيه.
///
/// قسم لوحده فوق صور التصميم، عشان الموظف يلاقي المكان على طول من غير ما
/// يدوّر بين الصور. الضغط على أي صورة يفتحها كبيرة ويتنقّل بينهم بالسحب.
class EmployeeSpacePhotosSection extends ConsumerWidget {
  const EmployeeSpacePhotosSection({super.key, required this.photos});

  final List<OrderPhoto> photos;

  /// أقصى صور بتظهر مصغّرة في الصف — الباقي بيتلم في «+٢» على آخر صورة.
  static const int _maxTiles = 4;

  static int _shown(int total) => total < _maxTiles ? total : _maxTiles;

  static List<OrderPhoto> placeOf(List<OrderPhoto> photos) => <OrderPhoto>[
        for (final p in photos)
          if (p.kind == 'place') p,
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = placeOf(photos);
    if (place.isEmpty) return const SizedBox.shrink();

    final text = StaffText.of(context);
    final paths = <String>[for (final p in place) p.path];
    final captions = <String?>[for (final p in place) p.caption];

    return Padding(
      padding: const EdgeInsets.only(bottom: StaffMetrics.gap),
      child: StaffCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('صور المكان', style: text.cardTitle),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: StaffMetrics.gap,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.staffAccentChipFill,
                    borderRadius:
                        BorderRadius.circular(StaffMetrics.radiusChip),
                  ),
                  child: Text(
                    '${formatCountAr(place.length)} صور',
                    style: text.s(11, FontWeight.w600, AppColors.staffTableText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: StaffMetrics.gap),
            Row(
              children: [
                for (var i = 0; i < _shown(place.length); i++) ...[
                  if (i > 0) const SizedBox(width: StaffMetrics.gap),
                  Expanded(
                    child: SizedBox(
                      height: StaffMetrics.photoTile,
                      child: StaffPhotoSlot(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StaffPhotoViewerScreen(
                              paths: paths,
                              captions: captions,
                              initialIndex: i,
                            ),
                          ),
                        ),
                        child: _SpaceThumb(
                          path: place[i].path,
                          more: i == _maxTiles - 1 ? place.length - _maxTiles : 0,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: StaffMetrics.gap),
            Text(
              'العميل رفعها بنفسه، واضغط عليها تكبر.',
              style: text.s(11, FontWeight.w400, AppColors.staffQuietText),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpaceThumb extends ConsumerWidget {
  const _SpaceThumb({required this.path, this.more = 0});

  final String path;
  final int more;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(staffSignedUrlProvider(staffPhotoKey('request-media', path)));
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
      child: url.when(
        data: (u) => AppImage(url: u, memCacheWidth: 240),
        loading: () => const Center(
          child: SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (_, __) => const Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 18,
            color: AppColors.staffPlaceholderIcon,
          ),
        ),
      ),
    );
    if (more <= 0) return image;
    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.heading.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
          ),
          child: Center(
            child: Text(
              '+${formatCountAr(more)}',
              style: StaffText.of(context)
                  .s(15, FontWeight.w700, AppColors.staffOnAccent),
            ),
          ),
        ),
      ],
    );
  }
}

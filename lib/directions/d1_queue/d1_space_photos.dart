// اتجاه ١ — صور المكان: الصور اللي العميل رفعها للمكان اللي هنشتغل فيه.
//
// قسم لوحده جوه شاشة الطلب، عشان الموظف يلاقيها على طول من غير ما يدوّر بين
// صور التصميم. الضغط على أي صورة يفتحها كبيرة ويتنقّل بينهم بالسحب.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_metrics.dart';
import '../../presentation/staff/staff_overlays.dart';
import '../../presentation/staff/staff_photo_gallery.dart';
import '../../presentation/widgets/app_image.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1SpacePhotos extends ConsumerWidget {
  const D1SpacePhotos({super.key, required this.photos});

  final List<OrderPhoto> photos;

  /// أقصى صور بتظهر مصغّرة في الصف — الباقي بيتلم في «+٢» على آخر صورة.
  static const int _maxTiles = 4;

  static List<OrderPhoto> placeOf(List<OrderPhoto> photos) => <OrderPhoto>[
        for (final p in photos)
          if (p.kind == 'place') p,
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final place = placeOf(photos);
    if (place.isEmpty) return const SizedBox.shrink();

    final paths = <String>[for (final p in place) p.path];
    final captions = <String?>[for (final p in place) p.caption];
    final shown = place.length < _maxTiles ? place.length : _maxTiles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        D1SectionTitle(
          title: 'صور المكان',
          hint: '${_photoCountAr(place.length)} · اضغط تكبر',
        ),
        D1Card(
          child: Row(
            children: [
              for (var i = 0; i < shown; i++) ...[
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
                      child: _D1SpaceThumb(
                        path: place[i].path,
                        more: i == _maxTiles - 1 ? place.length - _maxTiles : 0,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: D1.gap),
      ],
    );
  }
}

class _D1SpaceThumb extends ConsumerWidget {
  const _D1SpaceThumb({required this.path, this.more = 0});

  final String path;
  final int more;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('request-media', path)),
    );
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


/// كارط صور بعنوان وعدد ومصغّرات — نفس الشكل بالحرف لكارت المكان وكارت
/// التصميم، عشان الموظف يقرا الاتنين بنفس الطريقة وميفرقش بينهم غير بالعنوان.
///
/// لو النوع ده مفيهوش صور، الكارت بيقول «مفيش» — مبيختفيش. الغياب معلومة
/// للموظف، ومش من حقنا نخبيها عنه.
class D1PhotoCard extends ConsumerWidget {
  const D1PhotoCard({
    super.key,
    required this.title,
    required this.icon,
    required this.photos,
    this.bucket = 'request-media',
  });

  final String title;
  final IconData icon;
  final List<OrderPhoto> photos;
  final String bucket;

  /// أقصى صور بتظهر مصغّرة — الباقي بيتلم في «+٢» على آخر صورة.
  static const int maxTiles = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paths = <String>[for (final p in photos) p.path];
    final captions = <String?>[for (final p in photos) p.caption];
    final shown = photos.length < maxTiles ? photos.length : maxTiles;
    return D1Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.staffLabel),
              const SizedBox(width: 8),
              Text(
                title,
                style: StaffText.of(context)
                    .s(12.5, FontWeight.w700, AppColors.labelSection),
              ),
              const Spacer(),
              Text(
                photos.isEmpty ? 'مفيش' : _photoCountAr(photos.length),
                style: StaffText.of(context)
                    .s(12, FontWeight.w600, AppColors.staffBodyStrong),
              ),
            ],
          ),
          if (photos.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'العميل مبعتش صور من النوع ده.',
                style: StaffText.of(context)
                    .s(12, FontWeight.w400, AppColors.staffQuietText),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, c) {
                // تلات صور في السطر مهما كان عددهم — المصغّرة الواحدة
                // بتفضل بنفس مقاسها بدل ما تتمطّط بعرض الكارت كله.
                final tile = (c.maxWidth - StaffMetrics.gap * 2) / 3;
                return Row(
                  children: [
                    for (var i = 0; i < shown; i++) ...[
                      if (i > 0) const SizedBox(width: StaffMetrics.gap),
                      SizedBox(
                        width: tile,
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
                          child: _D1SpaceThumb(
                            path: photos[i].path,
                            more: i == maxTiles - 1
                                ? photos.length - maxTiles
                                : 0,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// صور الطلب مقسومة زي ما العميل بعتها: المكان اللي هنشتغل فيه، والصور
/// المرجعية (التصميم). كارتين منفصلين، كل واحد بعدده.
class D1OrderPhotos extends StatelessWidget {
  const D1OrderPhotos({super.key, required this.photos});

  final List<OrderPhoto> photos;

  static List<OrderPhoto> placeOf(List<OrderPhoto> photos) =>
      D1SpacePhotos.placeOf(photos);

  /// صور التصميم/المراجع — كل حاجة مش صورة مكان ومش صورة بعتها إحنا.
  static List<OrderPhoto> designOf(List<OrderPhoto> photos) => <OrderPhoto>[
        for (final p in photos)
          if (p.kind != 'place' && p.kind != 'expert_request') p,
      ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        D1PhotoCard(
          title: 'صور المكان',
          icon: Icons.photo_camera_outlined,
          photos: placeOf(photos),
        ),
        const SizedBox(height: 8),
        D1PhotoCard(
          title: 'صور التصميم',
          icon: Icons.design_services_outlined,
          photos: designOf(photos),
        ),
      ],
    );
  }
}

/// عدد الصور بالعربي الصح: واحدة، اتنين، تلاتة…
String _photoCountAr(int n) => switch (n) {
      1 => 'صورة واحدة',
      2 => 'صورتين',
      _ => '${formatCountAr(n)} صور',
    };

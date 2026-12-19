import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/theme.dart';
import '../widgets/app_image.dart';
import 'staff_data_display.dart';
import 'staff_metrics.dart';
import 'staff_overlays.dart';

/// Signed URL لملف واحد في الستوريج، متخزّن في الكاش بمفتاح (bucket|path).
/// اللينك بيتجاب وقت العرض وبيتقفل مع الشاشة — مفيش لينك منتهي متخزّن.
final staffSignedUrlProvider =
    FutureProvider.autoDispose.family<String, String>(
  (ref, key) async {
    final sep = key.indexOf('|');
    final bucket = key.substring(0, sep);
    final path = key.substring(sep + 1);
    return Supabase.instance.client.storage
        .from(bucket)
        .createSignedUrl(path, 600)
        .timeout(const Duration(seconds: 20));
  },
);

String staffPhotoKey(String bucket, String path) => '$bucket|$path';

/// شبكة صور حقيقية من أي bucket الموظف مسموح له يقراه.
/// الضغط على أي صورة يفتح شاشة كاملة بتكبير.
class StaffRemotePhotoGrid extends ConsumerWidget {
  const StaffRemotePhotoGrid({
    super.key,
    required this.paths,
    this.captions,
    this.bucket = 'request-media',
    this.crossAxisCount = 3,
    this.gap = 8,
    this.emptyLabel = 'مفيش صور',
  });

  final List<String> paths;
  final List<String?>? captions;
  final String bucket;
  final int crossAxisCount;
  final double gap;
  final String emptyLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (paths.isEmpty) return StaffNote(text: emptyLabel);

    final rows = <Widget>[];
    for (var i = 0; i < paths.length; i += crossAxisCount) {
      final end = (i + crossAxisCount).clamp(0, paths.length);
      rows.add(
        Padding(
          padding: EdgeInsets.only(
              bottom: i + crossAxisCount < paths.length ? gap : 0),
          child: Row(
            children: [
              for (var c = i; c < end; c++) ...[
                if (c > i) SizedBox(width: gap),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _StaffRemotePhotoTile(
                      bucket: bucket,
                      path: paths[c],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => StaffPhotoViewerScreen(
                            paths: paths,
                            captions: captions,
                            bucket: bucket,
                            initialIndex: c,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              // سد خانة الصف الأخير عشان الأعمدة تفضل متساوية
              for (var c = end; c < i + crossAxisCount; c++) ...[
                SizedBox(width: gap),
                const Expanded(child: SizedBox()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _StaffRemotePhotoTile extends ConsumerWidget {
  const _StaffRemotePhotoTile({
    required this.bucket,
    required this.path,
    required this.onTap,
  });

  final String bucket;
  final String path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(staffSignedUrlProvider(staffPhotoKey(bucket, path)));
    return StaffPhotoSlot(
      onTap: onTap,
      child: url.when(
        data: (u) => ClipRRect(
          borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
          child: AppImage(url: u, memCacheWidth: 400),
        ),
        loading: () => const Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (_, __) => const Center(
          child: Icon(Icons.broken_image_outlined,
              size: 18, color: AppColors.staffPlaceholderIcon),
        ),
      ),
    );
  }
}

/// شاشة عرض كاملة: خلفية سوداء، تكبير بإصبعين لحد ٥x، تنقل يمين/شمال،
/// عداد صور، ووصف أسفل الشاشة لو موجود.
class StaffPhotoViewerScreen extends ConsumerStatefulWidget {
  const StaffPhotoViewerScreen({
    super.key,
    required this.paths,
    this.captions,
    this.bucket = 'request-media',
    this.initialIndex = 0,
  });

  final List<String> paths;
  final List<String?>? captions;
  final String bucket;
  final int initialIndex;

  @override
  ConsumerState<StaffPhotoViewerScreen> createState() =>
      _StaffPhotoViewerScreenState();
}

class _StaffPhotoViewerScreenState
    extends ConsumerState<StaffPhotoViewerScreen> {
  late final PageController _page =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final captions = widget.captions;
    final caption = captions != null && _index < captions.length
        ? captions[_index]
        : null;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _page,
              itemCount: widget.paths.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) {
                final url = ref.watch(staffSignedUrlProvider(
                    staffPhotoKey(widget.bucket, widget.paths[i])));
                return url.when(
                  data: (u) => InteractiveViewer(
                    minScale: 1,
                    maxScale: 5,
                    child: SizedBox.expand(
                      child: AppImage(url: u, fit: BoxFit.contain),
                    ),
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                  error: (_, __) => const Center(
                    child: Text(
                      'الصورة مش متاحة',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'IBMPlexSansArabic',
                      ),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                  const Spacer(),
                  Text(
                    '${_index + 1} / ${widget.paths.length}',
                    style: StaffText.of(context).count.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
            if (caption != null && caption.isNotEmpty)
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: StaffText.of(context).cardKey.copyWith(color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

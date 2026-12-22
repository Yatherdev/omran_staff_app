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
        .timeout(const Duration(seconds: 10));
  },
);

String staffPhotoKey(String bucket, String path) => '$bucket|$path';

/// Signed URLs لدفعة صور في نداء واحد. الشبكة كانت بتعمل نداء لكل صورة
/// (٩ صور = ٩ رحلات قبل ما أول صورة تظهر)؛ دلوقتي نداء واحد للشبكة كلها.
final staffSignedUrlsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, ({String bucket, List<String> paths})>(
  (ref, key) async {
    if (key.paths.isEmpty) return const {};
    final rows = await Supabase.instance.client.storage
        .from(key.bucket)
        .createSignedUrls(key.paths, 600)
        .timeout(const Duration(seconds: 10));
    return {
      for (var i = 0; i < key.paths.length && i < rows.length; i++)
        key.paths[i]: rows[i].signedUrl,
    };
  },
);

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

    // نداء واحد لكل صور الشبكة بدل نداء لكل صورة.
    final urls = ref.watch(
      staffSignedUrlsProvider((bucket: bucket, paths: paths)),
    );
    final byPath = urls.valueOrNull ?? const <String, String>{};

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
                      url: byPath[paths[c]],
                      loading: urls.isLoading,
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

class _StaffRemotePhotoTile extends StatelessWidget {
  const _StaffRemotePhotoTile({
    required this.bucket,
    required this.path,
    required this.onTap,
    required this.url,
    required this.loading,
  });

  final String bucket;
  final String path;
  final VoidCallback onTap;

  /// اللينك الجاهز من نداء الشبكة الواحد؛ null معناها لسه أو فشل.
  final String? url;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return StaffPhotoSlot(
      onTap: onTap,
      child: url != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
              child: AppImage(url: url!, memCacheWidth: 400),
            )
          : Center(
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.broken_image_outlined,
                      size: 18, color: AppColors.staffPlaceholderIcon),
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

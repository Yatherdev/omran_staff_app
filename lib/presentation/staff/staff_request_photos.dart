import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/colors.dart';
import '../theme/staff_type.dart';
import 'staff_overlays.dart';

/// One customer-uploaded request photo (request_photos row).
/// [slotKey] is null for journey-v2 photos — never rendered.
class RequestPhotoItem {
  const RequestPhotoItem({
    required this.id,
    required this.storagePath,
    required this.kind,
    this.slotKey,
    this.note,
  });

  final String id;
  final String storagePath;
  final String kind; // reference | place | expert_request
  final String? slotKey;
  final String? note;

  String get kindLabelAr => switch (kind) {
        'place' => 'صورة المكان',
        'expert_request' => 'طلب الخبير',
        _ => 'صورة مرجعية',
      };
}

/// Signed URL for one storage object (request-media bucket, 1h).
Future<String> requestPhotoUrl(String storagePath) => Supabase.instance.client
    .storage
    .from('request-media')
    .createSignedUrl(storagePath, 3600);

/// Customer photos grid — real thumbnails with a kind badge, tap opens
/// a fullscreen zoomable viewer. Replaces the placeholder grid.
class StaffRequestPhotos extends StatelessWidget {
  const StaffRequestPhotos({
    super.key,
    required this.photos,
    this.crossAxisCount = 3,
    this.gap = 8,
  });

  final List<RequestPhotoItem> photos;
  final int crossAxisCount;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    return StaffPhotoGrid(
      itemCount: photos.length,
      crossAxisCount: crossAxisCount,
      gap: gap,
      onItemTap: (i) => _openViewer(context, i),
      itemBuilder: (i) => _Thumb(photo: photos[i]),
    );
  }

  void _openViewer(BuildContext context, int index) {
    showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (_) => _PhotoViewer(photos: photos, initialIndex: index),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.photo});
  final RequestPhotoItem photo;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: requestPhotoUrl(photo.storagePath),
      builder: (context, snap) {
        final url = snap.data;
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            color: const Color(0xFFE8DFD4),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (url != null)
                  CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const Center(
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    errorWidget: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.staffQuiet),
                  )
                else
                  const Center(
                      child: CircularProgressIndicator(strokeWidth: 2)),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(photo.kindLabelAr,
                        style: StaffText.sheetKey.copyWith(
                            color: Colors.white, fontSize: 10)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Fullscreen viewer: pinch-zoom + page swipe between photos.
class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.photos, required this.initialIndex});
  final List<RequestPhotoItem> photos;
  final int initialIndex;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => _ViewerPage(photo: widget.photos[i]),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 8,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 12,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.photos[_index].kindLabelAr} · ${_index + 1}/${widget.photos.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerPage extends StatelessWidget {
  const _ViewerPage({required this.photo});
  final RequestPhotoItem photo;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: requestPhotoUrl(photo.storagePath),
      builder: (context, snap) {
        final url = snap.data;
        if (url == null) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.white));
        }
        return InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.contain,
              errorWidget: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined, color: Colors.white54),
            ),
          ),
        );
      },
    );
  }
}

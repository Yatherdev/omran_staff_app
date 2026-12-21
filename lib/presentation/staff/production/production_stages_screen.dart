import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_labels.dart';
import '../staff_photo_gallery.dart';
import '../staff_toast.dart';
import 'production_actions_screens.dart';
import 'production_repository.dart';
import '../../widgets/app_image.dart';

// ---------------------------------------------------------------------------
// P-03 المراحل
// ---------------------------------------------------------------------------

class ProductionStagesScreen extends ConsumerStatefulWidget {
  const ProductionStagesScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<ProductionStagesScreen> createState() =>
      _ProductionStagesScreenState();
}

class _ProductionStagesScreenState
    extends ConsumerState<ProductionStagesScreen> {
  /// المرحلة اللي النجار اختارها. فاضية = أول مرحلة لسه ما اتسجلتش.
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final orderId = widget.orderId;
    final d = ref.watch(productionOrderProvider(orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'المراحل',
      loadingRows: 5,
      onClose: staffClose(context),
      subtitleOf: (m) =>
          '${(m['order'] as Map?)?['order_number'] ?? ''} · ${m['customer_name'] ?? ''}',
      children: (m) {
        // الترتيب من المفاتيح مش من `position`: القايمة كانت بتوصل بترتيب
        // غير مضمون (قراءات بدون order)، فالشاشة كانت بتبدأ بالتسليم.
        final defs = [...(m['stage_defs'] as List? ?? const [])]
          ..sort((a, b) => stageRankAr((a as Map)['key']?.toString())
              .compareTo(stageRankAr((b as Map)['key']?.toString())));
        final stageByKey = m['stage_by_key'] as Map? ?? const {};
        final photoCount = m['photo_count_by_stage'] as Map? ?? const {};
        final stagePhotos =
            m['stage_photos'] as Map? ?? const {};
        final names = m['stage_names'] as Map? ?? const {};
        // الترتيب عرض مش قاعدة: كل مرحلة لسه ما اتسجلتش متاحة للاختيار،
        // والسيرفر (`create_order_stage`) مش بيفرض ترتيب أصلًا.
        final open = <String>[
          for (final def in defs)
            if (!stageByKey.containsKey((def as Map)['key']?.toString() ?? ''))
              (def)['key'].toString(),
        ]..removeWhere((k) => k.isEmpty);
        final nextKey = open.isEmpty ? null : open.first;
        final selected = _picked != null && open.contains(_picked)
            ? _picked!
            : nextKey;
        final allDone = open.isEmpty;
        return [
          StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final def in defs)
                    Builder(builder: (_) {
                      final key = (def as Map)['key'] as String;
                      final st = stageByKey[key] as Map?;
                      final isNext = key == nextKey;
                      final done = st != null;
                      final sid = st?['id']?.toString() ?? '';
                      final photos = photoCount[sid];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: InkWell(
                          onTap: (photos ?? 0) == 0
                              ? null
                              : () => showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    builder: (_) => _StagePhotosSheet(
                                      orderId: orderId,
                                      stageName:
                                          names[key]?.toString() ?? stageNameAr(key),
                                      photos: [
                                        for (final p
                                            in (stagePhotos[sid]
                                                    as List? ??
                                                const []))
                                          Map<String, dynamic>.from(p as Map),
                                      ],
                                    ),
                                  ),
                          child: Row(
                          children: [
                            Icon(
                              done
                                  ? Icons.check_circle
                                  : isNext
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                              size: 18,
                              color: done
                                  ? const Color(0xFF3E7C4F)
                                  : isNext
                                      ? const Color(0xFFB7791F)
                                      : const Color(0xFF8A7C6F),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(names[key]?.toString() ?? stageNameAr(key),
                                      style: StaffText.of(context).cardTitle),
                                  Text(
                                    done
                                        ? '${formatDateArOr(st['happened_on']?.toString())} · ${photos == null ? '—' : formatCountAr(photos)} صور'
                                        : isNext
                                            ? 'المرحلة الجاية'
                                            : 'مستنية',
                                    style: StaffText.of(context).cardKey,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'كل مرحلة بتتسجل مرة واحدة، وبأي ترتيب تحبه · الصور بتوصل للعميل مع المرحلة.',
            ),
            const SizedBox(height: 16),
            if (!allDone && selected != null) ...[
              if (open.length > 1) ...[
                const StaffSectionHeader(title: 'اختار المرحلة'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final key in open)
                      StaffChip(
                        label: names[key]?.toString() ?? stageNameAr(key),
                        selected: key == selected,
                        onTap: () => setState(() => _picked = key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              StaffButton(
                label: 'سجّل ${names[selected] ?? stageNameAr(selected)}',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProductionRecordStageScreen(
                      orderId: orderId,
                      stageKey: selected,
                      stageName: names[selected]?.toString() ?? stageNameAr(selected),
                    ),
                  ),
                ),
              ),
            ]
            else
              const StaffNote(
                kind: StaffNoteKind.green,
                text: 'كل المراحل اتسجلت.',
              ),
            const SizedBox(height: 12),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'سجّل تأخير',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProductionDelayScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'إعادة تصنيع',
                  kind: StaffButtonKind.tertiary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProductionRemakeScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
            ]),
        ];
      },
    );
  }

}

/// Bottom sheet لعرض صور مرحلة مع حذف كل صورة على حدة.
class _StagePhotosSheet extends ConsumerWidget {
  const _StagePhotosSheet({
    required this.orderId,
    required this.stageName,
    required this.photos,
  });

  final String orderId;
  final String stageName;
  final List<Map<String, dynamic>> photos;

  Future<void> _delete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الصورة'),
        content: const Text('مش هتقدر ترجعها تاني — متأكد؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('لأ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('امسحها'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await deleteStagePhoto(photo['id'] as String);
      if (context.mounted) {
        staffToast(context, 'اتمسحت الصورة', kind: StaffToastKind.ok);
        Navigator.pop(context);
        ref.invalidate(productionOrderProvider(orderId));
      }
    } catch (_) {
      if (context.mounted) {
        staffToast(context, 'مش قادر أمسح الصورة — جرب تاني',
            kind: StaffToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('صور $stageName', style: StaffText.of(context).cardTitle),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: photos.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final p = photos[i];
                  final path = p['storage_path'] as String? ?? '';
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      children: [
                        SizedBox(
                          height: 180,
                          width: double.infinity,
                          child: path.isEmpty
                              ? const ColoredBox(
                                  color: Color(0xFFF5EFE7))
                              : _StagePhotoImage(
                                  bucket: 'order-stage-photos',
                                  path: path,
                                ),
                        ),
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  Colors.black.withValues(alpha: 0.55),
                            ),
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.white, size: 20),
                            onPressed: () => _delete(context, ref, p),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// صورة واحدة بالـ signed URL بتاعها.
class _StagePhotoImage extends ConsumerWidget {
  const _StagePhotoImage({required this.bucket, required this.path});

  final String bucket;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(
        staffSignedUrlProvider(staffPhotoKey(bucket, path)));
    return url.when(
      data: (u) => AppImage(url: u, fit: BoxFit.cover),
      loading: () => const ColoredBox(
          color: Color(0xFFF5EFE7),
          child: Center(child: CircularProgressIndicator())),
      error: (_, __) => const ColoredBox(
          color: Color(0xFFF5EFE7), child: Icon(Icons.broken_image)),
    );
  }
}

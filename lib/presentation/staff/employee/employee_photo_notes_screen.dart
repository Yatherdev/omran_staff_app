import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../theme/colors.dart';
import '../../theme/staff_type.dart';
import '../../widgets/app_image.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_metrics.dart';
import '../staff_photo_gallery.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_repository.dart';

/// الموظف بيكتب ملاحظة على صورة العميل (اضغط على المكان اللي فيه الملاحظة).
class EmployeePhotoNotesScreen extends ConsumerWidget {
  const EmployeePhotoNotesScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeOrderDetailProvider(orderId));
    final detail = async.valueOrNull;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'ملاحظات على الصور',
        subtitle: detail?.order.orderNumber ?? '',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        if (detail == null)
          const StaffLoadingTable(rows: 4)
        else if (detail.photos.isEmpty)
          const StaffNote(text: 'مفيش صور على الطلب ده')
        else ...[
          const StaffNote(
            text: 'اضغط على المكان في الصورة اللي عايز تعلّق عليه — العميل هيشوف الدبوس ويرد عليه.',
          ),
          const SizedBox(height: 12),
          for (final p in detail.photos)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _PhotoNoteCard(orderId: orderId, photo: p),
            ),
        ],
      ]),
    );
  }
}

class _PhotoNoteCard extends ConsumerWidget {
  const _PhotoNoteCard({required this.orderId, required this.photo});

  final String orderId;
  final OrderPhoto photo;

  Future<void> _addNote(
      BuildContext context, WidgetRef ref, double x, double y) async {
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ملاحظة على الصورة'),
        content: TextField(
          controller: text,
          maxLines: 3,
          decoration: const InputDecoration(
              hintText: 'مثال: المقاس هنا مش مناسب للباب'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('أضف')),
        ],
      ),
    );
    final body = text.text.trim();
    if (ok != true || body.isEmpty) return;
    try {
      await Supabase.instance.client.rpc('add_photo_annotation', params: {
        'p_photo_id': photo.id,
        'p_x': x,
        'p_y': y,
        'p_text': body,
      }).timeout(const Duration(seconds: 20));
      ref.invalidate(employeeOrderDetailProvider(orderId));
      if (context.mounted) {
        staffToast(context, 'اتضافت الملاحظة', kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url =
        ref.watch(staffSignedUrlProvider(staffPhotoKey('request-media', photo.path)));
    return StaffCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
            child: LayoutBuilder(
              builder: (ctx, c) => GestureDetector(
                onTapDown: (d) {
                  final x = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                  final y = (d.localPosition.dy / c.maxHeight).clamp(0.0, 1.0);
                  _addNote(context, ref, x, y);
                },
                child: SizedBox(
                  height: 220,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      url.when(
                        data: (u) => AppImage(url: u, fit: BoxFit.cover),
                        loading: () => const Center(
                            child: CircularProgressIndicator(strokeWidth: 2)),
                        error: (_, __) => const Icon(Icons.broken_image_outlined),
                      ),
                      for (var i = 0; i < photo.annotations.length; i++)
                        Positioned(
                          left: ((photo.annotations[i]['x'] as num?)?.toDouble() ??
                                      0.5) *
                                  (c.maxWidth - 22),
                          top: ((photo.annotations[i]['y'] as num?)?.toDouble() ??
                                      0.5) *
                                  200,
                          child: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: StaffText.cardKey
                                  .copyWith(color: Colors.white),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (photo.annotations.isEmpty)
            Text('مفيش ملاحظات على الصورة دي', style: StaffText.cardKey)
          else
            for (var i = 0; i < photo.annotations.length; i++) ...[
              Text(
                '${i + 1}. ${photo.annotations[i]['text'] ?? ''}',
                style: StaffText.cardBody,
              ),
              if ((photo.annotations[i]['reply'] as String?)?.isNotEmpty ??
                  false)
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 4),
                  child: Text(
                    'رد العميل: ${photo.annotations[i]['reply']}',
                    style: StaffText.cardKey,
                  ),
                ),
            ],
        ],
      ),
    );
  }
}

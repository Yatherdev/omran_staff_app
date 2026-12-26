// اتجاه ١ — كل صور الطلب في مكان واحد.
//
// القرار: «الصور اللي العميل بعتها كفاية؟ ولا محتاج صورة أوضح؟»
// فالشاشة بتجمع صور كل الوحدات في شبكة واحدة، ومعاها عدد الصور
// والصور اللي مش متربوطة بوحدة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1StaffGalleryScreen extends ConsumerWidget {
  const D1StaffGalleryScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = ref.watch(employeeOrderUnitsProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId));

    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'صور الطلب',
        subtitle: 'كل الصور اللي وصلت',
      ),
      body: units.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderUnitsProvider(orderId)),
        ),
        data: (data) {
          final photos = <_GalleryShot>[
            for (final u in data.units)
              for (final p in u.photoPaths)
                _GalleryShot(path: p, caption: u.name.isEmpty ? 'وحدة' : u.name),
            for (final p in (detail.valueOrNull?.photos ?? const <OrderPhoto>[]))
              _GalleryShot(path: p.path, caption: p.caption),
          ];
          final unlinked = data.units.fold<int>(0, (s, u) => s + u.unlinkedPhotoCount);

          if (photos.isEmpty) {
            return const D1Empty(
              title: 'مفيش صور',
              message: 'العميل مابعتش صور للطلب ده لسه.',
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'صور', value: formatNumberAr(photos.length)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'وحدات', value: formatNumberAr(data.units.length)),
                          if (unlinked > 0) ...[
                            const SizedBox(width: 18),
                            D1Stat(label: 'مش مربوطة', value: formatNumberAr(unlinked)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    LayoutBuilder(
                      builder: (context, c) {
                        final cols = c.maxWidth >= 905 ? 4 : 2;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: photos.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 3 / 2,
                          ),
                          itemBuilder: (context, i) => _GalleryTile(
                            shot: photos[i],
                            index: i,
                            total: photos.length,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'علّق',
                action: 'علّق على الصور',
                reason: '${formatNumberAr(photos.length)} صورة وصلت من العميل',
                onPressed: () => staffToast(
                  context,
                  'بتفتح ملاحظات الصور',
                  kind: StaffToastKind.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GalleryShot {
  const _GalleryShot({required this.path, required this.caption});
  final String path;
  final String caption;
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({
    required this.shot,
    required this.index,
    required this.total,
  });

  final _GalleryShot shot;
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => staffToast(
        context,
        'بتفتح صورة ${formatNumberAr(index + 1)} من ${formatNumberAr(total)}',
        kind: StaffToastKind.info,
      ),
      borderRadius: BorderRadius.circular(D1.radius),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.staffQuiet,
          borderRadius: BorderRadius.circular(D1.radius),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: Icon(
                Icons.image_outlined,
                size: 22,
                color: AppColors.staffPlaceholderIcon,
              ),
            ),
            PositionedDirectional(
              start: 6,
              bottom: 6,
              end: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  shot.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StaffText.of(context).s(10, FontWeight.w600, AppColors.heading),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

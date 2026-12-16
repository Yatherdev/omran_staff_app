import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';
import '../../core/theme/theme.dart';
import 'staff_metrics.dart';
import 'staff_scaffold.dart';

// ---------------------------------------------------------------------------
// Bottom sheet (component 16), responsive:
//   compact  -> bottom sheet, radius 18 top, grip, shadow 0 -8 24
//   medium   -> centred dialog, max width 480, radius 16, no grip
//   expanded -> side panel 420 wide pinned to the end side, full height
// ---------------------------------------------------------------------------

Future<T?> staffShowSheet<T>(
  BuildContext context, {
  required String title,
  Widget? child,
  List<Widget> actions = const [],
  VoidCallback? onClose,
}) {
  final bp = StaffBreakpoints.of(context);
  final content = _StaffSheetContent(
    title: title,
    actions: actions,
    onClose: onClose,
    showGrip: bp == StaffBreakpoint.compact,
    child: child,
  );

  switch (bp) {
    case StaffBreakpoint.compact:
      return showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: AppColors.staffSheetScrim,
        builder: (context) => Container(
          decoration: const BoxDecoration(
            color: AppColors.staffCard,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(StaffMetrics.radiusSheet),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.staffSheetShadow,
                blurRadius: 24,
                offset: Offset(0, -8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: content,
        ),
      );
    case StaffBreakpoint.medium:
      return showDialog<T>(
        context: context,
        barrierColor: AppColors.staffSheetScrim,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: StaffMetrics.sheetDialogWidth,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.staffCard,
                borderRadius: BorderRadius.circular(StaffMetrics.radiusDialog),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.staffSheetShadow,
                    blurRadius: 24,
                    offset: Offset(0, -8),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: content,
            ),
          ),
        ),
      );
    case StaffBreakpoint.expanded:
      return showDialog<T>(
        context: context,
        barrierColor: AppColors.staffSheetScrim,
        builder: (context) => Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Container(
            width: StaffMetrics.sheetPanelWidth,
            height: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.staffCard,
              borderRadius: BorderRadiusDirectional.only(
                topEnd: Radius.circular(StaffMetrics.radiusSheet),
                bottomEnd: Radius.circular(StaffMetrics.radiusSheet),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.staffSheetShadow,
                  blurRadius: 24,
                  offset: Offset(0, -8),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: content,
          ),
        ),
      );
  }
}

class _StaffSheetContent extends StatelessWidget {
  const _StaffSheetContent({
    required this.title,
    required this.actions,
    required this.onClose,
    required this.showGrip,
    this.child,
  });

  final String title;
  final List<Widget> actions;
  final VoidCallback? onClose;
  final bool showGrip;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showGrip)
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.staffBorder,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          Row(
            children: [
              Expanded(child: Text(title, style: StaffText.of(context).sheetTitle)),
              if (onClose != null)
                GestureDetector(
                  onTap: onClose,
                  child: const Icon(
                    Icons.close,
                    size: 20,
                    color: AppColors.staffCloseIcon,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (child != null) child!,
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            StaffLtr(
              child: Row(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: actions[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Key/value grid inside a sheet: two equal columns, 10 row gap, 16 column
/// gap; key 11.5 quiet, value 14/600.
class StaffSheetKVGrid extends StatelessWidget {
  const StaffSheetKVGrid({super.key, required this.items});

  final List<StaffSheetKV> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final pair = items.sublist(i, i + 2 > items.length ? items.length : i + 2);
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < items.length ? 10 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _KV(item: pair[0])),
              const SizedBox(width: 16),
              Expanded(
                child: pair.length > 1 ? _KV(item: pair[1]) : const SizedBox(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class StaffSheetKV {
  const StaffSheetKV({required this.key, required this.value});

  final String key;
  final String value;
}

class _KV extends StatelessWidget {
  const _KV({required this.item});

  final StaffSheetKV item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.key, style: StaffText.of(context).sheetKey),
        const SizedBox(height: 2),
        Text(item.value, style: StaffText.of(context).sheetValue),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Photo slot (component 18) + grid
// ---------------------------------------------------------------------------

/// Square photo slot: quiet fill, #DDD5CA border, radius 9, camera glyph
/// 18 stroke #A79B8D centred. Pass [child] for a filled photo.
class StaffPhotoSlot extends StatelessWidget {
  const StaffPhotoSlot({
    super.key,
    this.onTap,
    this.child,
    this.dashed = false,
  });

  final VoidCallback? onTap;
  final Widget? child;

  /// Dashed #C9BCA9 1.5 border — the empty signature slot.
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusPhoto),
        border: dashed
            ? null
            : Border.all(color: AppColors.staffBorder),
      ),
      child: child ??
          const Center(
            child: Icon(
              Icons.photo_camera_outlined,
              size: 18,
              color: AppColors.staffPlaceholderIcon,
            ),
          ),
    );
    if (!dashed) {
      return GestureDetector(onTap: onTap, child: box);
    }
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedBorderPainter(),
        child: box,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.staffDashBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const dash = 5.0;
    const gap = 4.0;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(StaffMetrics.radiusPhoto),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(
          metric.extractPath(distance, next),
          paint,
        );
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}

/// Photo grid: square slots, [gap] spacing, camera slot always last.
class StaffPhotoGrid extends StatelessWidget {
  const StaffPhotoGrid({
    super.key,
    required this.itemCount,
    required this.crossAxisCount,
    this.gap = 8,
    this.onItemTap,
    this.onAddTap,
    this.itemBuilder,
  });

  final int itemCount;
  final int crossAxisCount;
  final double gap;
  final void Function(int index)? onItemTap;
  final VoidCallback? onAddTap;

  /// Builds the visual for a filled slot; null renders the camera glyph.
  final Widget Function(int index)? itemBuilder;

  @override
  Widget build(BuildContext context) {
    // camera slot only when an add handler exists — read-only grids
    // (e.g. customer photos) must not show a trailing camera tile.
    final total = itemCount + (onAddTap != null ? 1 : 0);
    final rows = <Widget>[];
    for (var i = 0; i < total; i += crossAxisCount) {
      final end = (i + crossAxisCount).clamp(0, total);
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + crossAxisCount < total ? gap : 0),
          child: Row(
            children: [
              for (var c = i; c < end; c++) ...[
                if (c > i) SizedBox(width: gap),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: c < itemCount
                        ? StaffPhotoSlot(
                            onTap: onItemTap == null
                                ? null
                                : () => onItemTap!(c),
                            child: itemBuilder?.call(c),
                          )
                        : StaffPhotoSlot(onTap: onAddTap),
                  ),
                ),
              ],
              // fill the row when the last row is not full
              for (var c = end; c < i + crossAxisCount; c++) ...[
                const SizedBox(width: 8),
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

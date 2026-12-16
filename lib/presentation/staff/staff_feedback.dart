import 'package:flutter/material.dart';

import '../../core/theme/theme.dart';
import '../../core/theme/theme.dart';
import 'staff_controls.dart';
import 'staff_metrics.dart';

// ---------------------------------------------------------------------------
// Status chip set (component 19): the only six tones in the app.
// ---------------------------------------------------------------------------

enum StaffChipTone { green, amber, red, neutral, accent, blue }

class StaffStatusChip extends StatelessWidget {
  const StaffStatusChip({super.key, required this.label, required this.tone});

  final String label;
  final StaffChipTone tone;

  @override
  Widget build(BuildContext context) {
    final (fill, text) = switch (tone) {
      StaffChipTone.green => (AppColors.staffOkFill, AppColors.staffOkText),
      StaffChipTone.amber =>
        (AppColors.staffAmberFill, AppColors.staffAmberText),
      StaffChipTone.red => (AppColors.staffBadFill, AppColors.staffBadText),
      StaffChipTone.neutral =>
        (AppColors.staffQuiet, AppColors.staffLabel),
      StaffChipTone.accent =>
        (AppColors.staffAccentChipFill, AppColors.primary),
      StaffChipTone.blue =>
        (AppColors.staffBlueChipFill, AppColors.staffBlueChipText),
    };
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(StaffMetrics.radiusStatusChip),
        ),
        child: Text(label, style: StaffText.of(context).statusChip.copyWith(color: text)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Global states (spec GLOBAL STATES): empty, loading, error, offline.
// ---------------------------------------------------------------------------

/// Empty state: icon 34 stroke #A79B8D, title 15/700, one 12.5 quiet line,
/// optional primary action. No illustration.
class StaffEmptyState extends StatelessWidget {
  const StaffEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: AppColors.staffPlaceholderIcon),
            const SizedBox(height: 10),
            Text(title, style: StaffText.of(context).stateTitle, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 4),
              Text(
                message!,
                style: StaffText.of(context).stateBody,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              StaffButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading state: skeleton rows in the table's own geometry, quiet fill,
/// no spinner, no shimmer. App bar and KPI strip keep final size.
class StaffLoadingTable extends StatelessWidget {
  const StaffLoadingTable({
    super.key,
    this.rows = 5,
    this.columns = 4,
  });

  final int rows;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusTable),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // header geometry
          Container(
            height: 39,
            color: AppColors.staffQuiet,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                for (var i = 0; i < columns; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.staffQuiet,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          for (var r = 0; r < rows; r++)
            Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.staffHairline),
                ),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < columns; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      flex: i == 0 ? 2 : 1,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.staffQuiet,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Error state: icon 34 stroke #8C3A2B, title 15/700, 12.5 message,
/// secondary «جرّب تاني». Never a dialog.
class StaffErrorState extends StatelessWidget {
  const StaffErrorState({
    super.key,
    required this.message,
    this.title = 'حصلت مشكلة',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 34,
              color: AppColors.staffBadText,
            ),
            const SizedBox(height: 10),
            Text(title, style: StaffText.of(context).stateTitle, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              message,
              style: StaffText.of(context).stateBody,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              StaffButton(
                label: 'جرّب تاني',
                kind: StaffButtonKind.secondary,
                onPressed: onRetry,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Offline strip pinned under the app bar: 1px #E9D6B8 edge, #FFF7E8 fill,
/// 12 #8A5207 text, optional local-queue count line.
class StaffOfflineStrip extends StatelessWidget {
  const StaffOfflineStrip({super.key, required this.text, this.queueText});

  final String text;
  final String? queueText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.staffAmberFill,
        border: Border(bottom: BorderSide(color: AppColors.staffAmberBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: StaffText.of(context).note),
          if (queueText != null)
            Text(queueText!, style: StaffText.of(context).note),
        ],
      ),
    );
  }
}

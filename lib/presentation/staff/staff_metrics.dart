import 'package:flutter/widgets.dart';

/// Responsive breakpoints — the only place widths are read (staff spec
/// RESPONSIVE). compact < 600, medium 600–904, expanded >= 905.
enum StaffBreakpoint { compact, medium, expanded }

abstract final class StaffBreakpoints {
  static const double compactMax = 600;
  static const double mediumMax = 905;

  static StaffBreakpoint ofWidth(double width) => width < compactMax
      ? StaffBreakpoint.compact
      : width < mediumMax
          ? StaffBreakpoint.medium
          : StaffBreakpoint.expanded;

  static StaffBreakpoint of(BuildContext context) =>
      ofWidth(MediaQuery.sizeOf(context).width);
}

/// Measured staff-spec dimensions (logical px at the 390x844 frame).
abstract final class StaffMetrics {
  static const double appBarHeight = 56;
  static const double navHeight = 62;
  static const double buttonHeight = 46;
  static const double tertiaryHeight = 42;
  static const double iconButtonSize = 32;

  static const double radiusCard = 10;
  static const double radiusControl = 9;
  static const double radiusChip = 8;
  static const double radiusStatusChip = 5;
  static const double radiusSheet = 18;
  static const double radiusDialog = 16;
  static const double radiusPhoto = 9;
  static const double radiusTable = 10;

  /// صور المكان في شاشة الطلب: مقاس المصغّرة والمسافة بينها.
  static const double photoTile = 64;
  static const double gap = 8;

  /// Content column caps (staff spec RESPONSIVE).
  static const double contentForm = 560;
  static const double contentList = 1100;
  static const double contentReading = 720;
  static const double railCollapsedWidth = 88;
  static const double railExtendedWidth = 220;
  static const double masterListWidth = 380;
  static const double sheetPanelWidth = 420;
  static const double sheetDialogWidth = 480;

  /// Body padding per breakpoint: 16 compact, 24 medium, 32 expanded.
  static EdgeInsets bodyPadding(StaffBreakpoint bp) => EdgeInsets.fromLTRB(
        bp == StaffBreakpoint.compact
            ? 16
            : bp == StaffBreakpoint.medium
                ? 24
                : 32,
        16,
        bp == StaffBreakpoint.compact
            ? 16
            : bp == StaffBreakpoint.medium
                ? 24
                : 32,
        12,
      );

  /// Photo grid columns: 3 compact, 4 medium, 6 expanded.
  static int photoColumns(StaffBreakpoint bp) => switch (bp) {
        StaffBreakpoint.compact => 3,
        StaffBreakpoint.medium => 4,
        StaffBreakpoint.expanded => 6,
      };
}

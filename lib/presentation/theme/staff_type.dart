import 'package:flutter/material.dart';

import 'colors.dart';

/// Staff-app text styles. One family only: IBM Plex Sans Arabic
/// (Regular + Bold bundled; spec weight 600 resolves to the nearest
/// bundled weight, Bold). No other font, no fallback for UI text.
abstract final class StaffText {
  static const String family = 'IBMPlexSansArabic';

  static TextStyle s(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
    double? spacing,
    TextDecoration? decoration,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: spacing,
        color: color,
        decoration: decoration,
      );

  // App bar (56 high, walnut fill).
  static TextStyle get appBarTitle =>
      s(19, FontWeight.w700, AppColors.staffOnAccent, height: 1.25);
  static TextStyle get appBarSubtitle =>
      s(11.5, FontWeight.w400, AppColors.staffAppBarSubtitle);

  // KPI strip.
  static TextStyle get kpiLabel =>
      s(11.5, FontWeight.w400, AppColors.staffLabel);
  static TextStyle get kpiValue =>
      s(25, FontWeight.w700, AppColors.heading, spacing: -0.4);
  static TextStyle get kpiDetail =>
      s(11, FontWeight.w600, AppColors.staffQuietText);

  // Table.
  static TextStyle get tableHeader =>
      s(11.5, FontWeight.w400, AppColors.staffLabel);
  static TextStyle get tableBody =>
      s(13, FontWeight.w400, AppColors.heading);
  static TextStyle get tableName =>
      s(13.5, FontWeight.w400, AppColors.heading);
  static TextStyle get tableSecondary =>
      s(11, FontWeight.w400, AppColors.staffQuietText);
  static TextStyle get tableCode =>
      s(13, FontWeight.w700, AppColors.heading);
  static TextStyle get tableAmount =>
      s(13.5, FontWeight.w700, AppColors.heading);

  // Card.
  static TextStyle get cardTitle => s(15, FontWeight.w700, AppColors.heading);
  static TextStyle get cardBody =>
      s(13, FontWeight.w400, AppColors.staffBodyStrong);
  static TextStyle get cardKey =>
      s(13, FontWeight.w400, AppColors.staffLabel);
  static TextStyle get cardValue =>
      s(13, FontWeight.w600, AppColors.staffBodyStrong);
  static TextStyle get cardValueBold =>
      s(13, FontWeight.w700, AppColors.staffBodyStrong);

  // Note line.
  static TextStyle get note =>
      s(12, FontWeight.w400, AppColors.staffAmberText, height: 1.5);
  static TextStyle get noteGreen =>
      s(12, FontWeight.w400, AppColors.staffOkText, height: 1.5);

  // Filter chips.
  static TextStyle get filterChip =>
      s(11.5, FontWeight.w400, AppColors.staffTableText);
  static TextStyle get filterChipSelected =>
      s(11.5, FontWeight.w600, AppColors.staffOnAccent);

  // Buttons.
  static TextStyle get buttonPrimary =>
      s(14, FontWeight.w700, AppColors.staffOnAccent);
  static TextStyle get buttonSecondary =>
      s(14, FontWeight.w600, AppColors.staffTableText);
  static TextStyle get buttonTertiary =>
      s(13, FontWeight.w600, AppColors.staffTableText);

  // Filter bar.
  static TextStyle get filterLabel =>
      s(12.5, FontWeight.w400, AppColors.staffTableText);
  static TextStyle get filterValue =>
      s(11.5, FontWeight.w400, AppColors.staffQuietText);
  static TextStyle get searchHint =>
      s(13, FontWeight.w400, AppColors.staffQuietText);

  // Count row.
  static TextStyle get count => s(12.5, FontWeight.w400, AppColors.staffLabel);
  static TextStyle get countBold =>
      s(12.5, FontWeight.w700, AppColors.heading);

  // Section header.
  static TextStyle get sectionTitle =>
      s(16, FontWeight.w700, AppColors.heading);
  static TextStyle get sectionQualifier =>
      s(12, FontWeight.w400, AppColors.staffQuietText);
  static TextStyle get sectionAction =>
      s(13, FontWeight.w600, AppColors.primary);

  // Tabs.
  static TextStyle get tab => s(13, FontWeight.w600, AppColors.staffLabel);
  static TextStyle get tabActive => s(13, FontWeight.w600, AppColors.primary);

  // Bottom sheet.
  static TextStyle get sheetTitle =>
      s(17, FontWeight.w700, AppColors.heading);
  static TextStyle get sheetKey =>
      s(11.5, FontWeight.w400, AppColors.staffQuietText);
  static TextStyle get sheetValue =>
      s(14, FontWeight.w600, AppColors.staffBodyStrong);

  // Timeline.
  static TextStyle get timelineText =>
      s(13, FontWeight.w400, AppColors.heading);
  static TextStyle get timelineTime =>
      s(11.5, FontWeight.w400, AppColors.staffQuietText);

  // Status chip.
  static TextStyle get statusChip => s(11, FontWeight.w600, AppColors.heading);

  // Global states.
  static TextStyle get stateTitle => s(15, FontWeight.w700, AppColors.heading);
  static TextStyle get stateBody =>
      s(12.5, FontWeight.w400, AppColors.staffLabel);
  static TextStyle get stateAction =>
      s(14, FontWeight.w600, AppColors.staffTableText);
}

/// Staff app theme: Plex everywhere, walnut app bars are drawn per-screen.
ThemeData buildStaffTheme() {
  final base = ThemeData.light(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.page,
    canvasColor: AppColors.page,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.staffOnAccent,
      surface: AppColors.staffCard,
      onSurface: AppColors.heading,
      error: AppColors.staffBadText,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: StaffText.family,
      bodyColor: AppColors.heading,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.staffOnAccent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: StaffText.family,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: AppColors.staffOnAccent,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.staffHairline,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.heading,
      contentTextStyle:
          StaffText.s(13, FontWeight.w400, AppColors.staffOnAccent),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.staffCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.staffCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.staffQuiet,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.staffInputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.staffInputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      hintStyle: StaffText.searchHint,
    ),
  );
}

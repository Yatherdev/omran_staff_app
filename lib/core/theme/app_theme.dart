import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';
import 'responsive.dart';

/// The app theme, built from the tokens only. The walnut app bar is drawn by the
/// screen that owns it.
///
/// The Material text slots keep the framework sizes on purpose: overriding them
/// would move text inside every dialog, button and list tile at once. The app's
/// own text always comes from [StaffText].
ThemeData buildStaffTheme(Sizes sizes) {
  final text = StaffText(sizes);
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
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.staffOnAccent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: text.appBarTitle,
    ),
    dividerTheme: DividerThemeData(
      color: AppColors.staffHairline,
      thickness: sizes.d(AppBorder.hairline),
      space: sizes.d(AppBorder.hairline),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.heading,
      contentTextStyle: text.snackBar,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: sizes.radius(AppRadius.snack)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.staffCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(sizes.d(AppRadius.sheet)),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.staffCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: sizes.radius(AppRadius.card)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.staffQuiet,
      contentPadding: sizes.pad(
        const EdgeInsets.symmetric(
          horizontal: AppSpace.s12,
          vertical: AppSpace.s11,
        ),
      ),
      border: _fieldBorder(sizes, AppColors.staffInputBorder),
      enabledBorder: _fieldBorder(sizes, AppColors.staffInputBorder),
      focusedBorder:
          _fieldBorder(sizes, AppColors.primary, width: AppBorder.focus),
      hintStyle: text.searchHint,
      // عنوان الخانة (labelText) لازم يبقى بخط التطبيق زي باقي النصوص؛ من
      // غير كده Material بيرسمه بخط افتراضي تاني، والعربي بيطلع شكل مختلف.
      labelStyle: text.searchHint,
      floatingLabelStyle: text.searchHint.copyWith(
        color: AppColors.primary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

OutlineInputBorder _fieldBorder(
  Sizes sizes,
  Color color, {
  double width = AppBorder.hairline,
}) =>
    OutlineInputBorder(
      borderRadius: sizes.radius(AppRadius.field),
      borderSide: BorderSide(color: color, width: sizes.d(width)),
    );

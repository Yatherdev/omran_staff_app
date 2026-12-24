import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'responsive.dart';

/// The staff screens read their text from [StaffText]; [AppText] is the shared
/// scale the copy under it uses. No widget builds a TextStyle and no file
/// outside this one writes a fontSize.
///
/// The number passed to [_style] is the design size. [Sizes.f] scales it for the
/// tablet or phone in hand and clamps it to the style's own floor and ceiling.
/// Line heights are unitless multipliers, so they follow the font size.
final class StaffText {
  const StaffText(this._sizes);

  final Sizes _sizes;

  static StaffText of(BuildContext context) => StaffText(Sizes.of(context));

  static const String family = 'IBMPlexSansArabic';

  /// [chrome] للنصوص اللي جوه شريط ارتفاعه ثابت (الهيدر والتابات): دي
  /// مبتكبرش على التابلت لأن الشريط نفسه مش بيكبر، وكانت بتطلع بره الشريط.
  TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    bool chrome = false,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: _sizes.f(size) * (chrome ? 1.0 : _sizes.wideBoost),
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
        decoration: decoration,
      );

  /// Free-form style for one-off sizes the named getters do not cover.
  TextStyle s(
    double size,
    FontWeight weight,
    Color color, {
    double? height,
    double? spacing,
    TextDecoration? decoration,
  }) =>
      _style(
        size: size,
        weight: weight,
        color: color,
        height: height,
        letterSpacing: spacing,
        decoration: decoration,
      );

  TextStyle get appBarTitle => _style(size: 19, weight: FontWeight.w700, color: AppColors.staffOnAccent, height: 1.25, chrome: true);
  TextStyle get appBarSubtitle => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffAppBarSubtitle, chrome: true);
  TextStyle get kpiLabel => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffLabel);
  TextStyle get kpiValue => _style(size: 25, weight: FontWeight.w700, color: AppColors.heading, letterSpacing: -0.4);
  TextStyle get kpiDetail => _style(size: 11, weight: FontWeight.w600, color: AppColors.staffQuietText);
  TextStyle get tableHeader => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffLabel);
  TextStyle get tableBody => _style(size: 13, weight: FontWeight.w400, color: AppColors.heading);
  TextStyle get tableName => _style(size: 13.5, weight: FontWeight.w400, color: AppColors.heading);
  TextStyle get tableSecondary => _style(size: 11, weight: FontWeight.w400, color: AppColors.staffQuietText);
  TextStyle get tableCode => _style(size: 13, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get tableAmount => _style(size: 13.5, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get cardTitle => _style(size: 15, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get cardBody => _style(size: 13, weight: FontWeight.w400, color: AppColors.staffBodyStrong);
  TextStyle get cardKey => _style(size: 13, weight: FontWeight.w400, color: AppColors.staffLabel);
  TextStyle get cardValue => _style(size: 13, weight: FontWeight.w600, color: AppColors.staffBodyStrong);
  TextStyle get cardValueBold => _style(size: 13, weight: FontWeight.w700, color: AppColors.staffBodyStrong);
  TextStyle get note => _style(size: 12, weight: FontWeight.w400, color: AppColors.staffAmberText, height: 1.5);
  TextStyle get noteGreen => _style(size: 12, weight: FontWeight.w400, color: AppColors.staffOkText, height: 1.5);
  TextStyle get filterChip => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffTableText);
  TextStyle get filterChipSelected => _style(size: 11.5, weight: FontWeight.w600, color: AppColors.staffOnAccent);
  TextStyle get buttonPrimary => _style(size: 14, weight: FontWeight.w700, color: AppColors.staffOnAccent);
  TextStyle get buttonSecondary => _style(size: 14, weight: FontWeight.w600, color: AppColors.staffTableText);
  TextStyle get buttonTertiary => _style(size: 13, weight: FontWeight.w600, color: AppColors.staffTableText);
  TextStyle get filterLabel => _style(size: 12.5, weight: FontWeight.w400, color: AppColors.staffTableText);
  TextStyle get filterValue => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffQuietText);
  TextStyle get searchHint => _style(size: 13, weight: FontWeight.w400, color: AppColors.staffQuietText);
  TextStyle get count => _style(size: 12.5, weight: FontWeight.w400, color: AppColors.staffLabel);
  TextStyle get countBold => _style(size: 12.5, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get sectionTitle => _style(size: 16, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get sectionQualifier => _style(size: 12, weight: FontWeight.w400, color: AppColors.staffQuietText);
  TextStyle get sectionAction => _style(size: 13, weight: FontWeight.w600, color: AppColors.primary);
  TextStyle get tab => _style(size: 13, weight: FontWeight.w600, color: AppColors.staffLabel, chrome: true);
  TextStyle get tabActive => _style(size: 13, weight: FontWeight.w600, color: AppColors.primary, chrome: true);
  TextStyle get sheetTitle => _style(size: 17, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get sheetKey => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffQuietText);
  TextStyle get sheetValue => _style(size: 14, weight: FontWeight.w600, color: AppColors.staffBodyStrong);
  TextStyle get timelineText => _style(size: 13, weight: FontWeight.w400, color: AppColors.heading);
  TextStyle get timelineTime => _style(size: 11.5, weight: FontWeight.w400, color: AppColors.staffQuietText);
  TextStyle get statusChip => _style(size: 11, weight: FontWeight.w600, color: AppColors.heading);
  TextStyle get stateTitle => _style(size: 15, weight: FontWeight.w700, color: AppColors.heading);
  TextStyle get stateBody => _style(size: 12.5, weight: FontWeight.w400, color: AppColors.staffLabel);
  TextStyle get stateAction => _style(size: 14, weight: FontWeight.w600, color: AppColors.staffTableText);
  TextStyle get snackBar => _style(size: 13, weight: FontWeight.w400, color: AppColors.staffOnAccent);
}

/// The shared scale the copy under the staff widgets uses.
final class AppText {
  const AppText(this._sizes);

  final Sizes _sizes;

  static AppText of(BuildContext context) => AppText(Sizes.of(context));

  static const String kufi = 'NotoKufiArabic';
  static const String sans = StaffText.family;

  TextStyle _style({
    required double size,
    required FontWeight weight,
    Color? color,
    String family = sans,
    double? height,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: _sizes.f(size),
        fontWeight: weight,
        height: height,
        color: color,
      );

  TextStyle get brandDisplay => _style(
      size: 34, weight: FontWeight.w800, color: AppColors.heading, height: 1.3, family: kufi);
  TextStyle get display => _style(size: 28, weight: FontWeight.w700, color: AppColors.heading, height: 1.35);
  TextStyle get title => _style(size: 20, weight: FontWeight.w700, color: AppColors.heading, height: 1.4);
  TextStyle get section => _style(size: 16, weight: FontWeight.w700, color: AppColors.heading, height: 1.4);
  TextStyle get body => _style(size: 14, weight: FontWeight.w400, color: AppColors.body, height: 1.6);
  TextStyle get bodyMedium => _style(size: 14, weight: FontWeight.w500, color: AppColors.body, height: 1.6);
  TextStyle get caption => _style(size: 12, weight: FontWeight.w400, color: AppColors.muted, height: 1.5);
  TextStyle get tiny => _style(size: 10, weight: FontWeight.w400, color: AppColors.muted, height: 1.4);
}

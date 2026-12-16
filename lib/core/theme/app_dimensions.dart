import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Every length in the app, in design units. A screen never writes a number.
abstract final class AppSpace {
  static const double s1 = 1;
  static const double s2 = 2;
  static const double s3 = 3;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s7 = 7;
  static const double s8 = 8;
  static const double s9 = 9;
  static const double s10 = 10;
  static const double s11 = 11;
  static const double s12 = 12;
  static const double s13 = 13;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s18 = 18;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;

  static const double screenPadding = s16;

  // Old names, same values. Removed when the last screen moves to sN.
  static const double x1 = s4;
  static const double x2 = s8;
  static const double x3 = s12;
  static const double x4 = s16;
  static const double x5 = s20;
  static const double x6 = s24;
  static const double x8 = s32;
}

abstract final class AppRadius {
  static const double card = 16;
  static const double tile = 12;
  static const double button = 14;
  static const double chip = 999;
  static const double sheetTop = 24;
  static const double sheet = 18;
  static const double field = 8;
  static const double snack = 9;
  static const double badge = 9;
  static const double row = 10;
}

abstract final class AppSize {
  /// Walnut app bar. The height is fixed per the approved screen.
  static const double appBar = 56;
}

abstract final class AppIconSize {
  static const double xs = 12;
  static const double sm = 13;
  static const double md = 14;
  static const double base = 16;
  static const double lg = 18;
  static const double xl = 20;
  static const double xxl = 22;
  static const double action = 34;
  static const double display = 48;
}

abstract final class AppBorder {
  static const double hairline = 1;
  static const double focus = 1.5;
}

abstract final class AppShadow {
  static const List<BoxShadow> card = [
    BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> sheet = [
    BoxShadow(
      color: AppColors.staffSheetShadow,
      blurRadius: 24,
      offset: Offset(0, -8),
    ),
  ];
  static const List<BoxShadow> toast = [
    BoxShadow(color: AppColors.staffToastShadow, blurRadius: 14, offset: Offset(0, 4)),
  ];
}

abstract final class AppDuration {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration toast = Duration(milliseconds: 3200);
}

/// Network waits. Time is not a screen size, so these never scale.
abstract final class AppTimeout {
  static const Duration short = Duration(seconds: 15);
  static const Duration base = Duration(seconds: 20);
  static const Duration long = Duration(seconds: 25);
  static const Duration upload = Duration(seconds: 40);
}

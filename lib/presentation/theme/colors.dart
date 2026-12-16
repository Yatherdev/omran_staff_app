// Copied from omran/lib/presentation/theme/colors.dart on 2026-12-08. Keep in sync by hand — see SHARED_CODE.md.
import 'package:flutter/widgets.dart';

/// Omran color tokens — warm grey page + walnut brand theme
/// (omran-theme-ramadi-jawz). Widgets read roles/tokens, never raw hex.
abstract final class AppColors {
  // Surface roles.
  static const Color page = Color(0xFFF0EDE9);
  static const Color surface = Color(0xFFFCFBF9);
  static const Color cardTop = Color(0xFFF7F4F0);
  static const Color cardBottom = Color(0xFFE9E2DA);
  static const Color cardBorder = Color(0xFF4E3423);
  static const Color hairline = Color(0xFFE0D8CF);
  static const Color inputFill = Color(0xFFF2EEE9);

  // Text roles.
  static const Color heading = Color(0xFF2A1D14);
  static const Color body = Color(0xFF4E4034);
  static const Color muted = Color(0xFF655548);
  static const Color disabledText = Color(0xFFA79A8C);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Brand roles.
  static const Color primary = Color(0xFF4E3423);
  static const Color accent = Color(0xFF7C5530);
  static const Color labelSection = Color(0xFF7A5A2E);

  // Semantic roles.
  static const Color success = Color(0xFF3F6B4A);
  static const Color successTint = Color(0xFFE8EFE8);
  static const Color warning = Color(0xFF8A5A12);
  static const Color warningTint = Color(0xFFF7EDDA);
  static const Color error = Color(0xFFA8402A);
  static const Color errorTint = Color(0xFFF8E8E3);
  static const Color errorBorder = Color(0xFFEFD9D2);

  // Navigation roles.
  static const Color navIdle = Color(0xFF6E5F51);
  static const Color navActive = Color(0xFF4E3423);

  // Overlay roles.
  static const Color scrim = Color(0x991A140F);
  static const Color shadow = Color(0x1A2A1D14);

  // Illustration palette (locked — product art only, never UI).
  static const Color oak = Color(0xFF6B4528);
  static const Color oakMid = Color(0xFF8A5B38);
  static const Color oakHighlight = Color(0xFFC9A27A);

  // ---- Legacy ramps kept for existing widgets; values re-skinned ----

  // Warm neutral ramp (was oak). 100-900 light->dark.
  static const Color oak100 = page;
  static const Color oak200 = inputFill;
  static const Color oak300 = hairline;
  static const Color oak400 = Color(0xFFD9D0C4);
  static const Color oak500 = muted;
  static const Color oak600 = body;
  static const Color oak700 = primary;
  static const Color oak800 = Color(0xFF3A2C22);
  static const Color oak900 = heading;

  // Calm green ramp (was sage), anchored on success.
  static const Color sage100 = successTint;
  static const Color sage200 = Color(0xFFDDE7DE);
  static const Color sage300 = Color(0xFFC9D8CB);
  static const Color sage400 = Color(0xFFAEC6B4);
  static const Color sage500 = Color(0xFF8FAF99);
  static const Color sage600 = Color(0xFF6E9478);
  static const Color sage700 = success;
  static const Color sage800 = Color(0xFF35593D);
  static const Color sage900 = Color(0xFF2A4530);

  // Warm alert ramp (was clay), anchored on warning/error.
  static const Color clay100 = errorTint;
  static const Color clay200 = errorBorder;
  static const Color clay300 = Color(0xFFE2BCAE);
  static const Color clay400 = Color(0xFFD69C8B);
  static const Color clay500 = Color(0xFFC9806B);
  static const Color clay600 = Color(0xFFB35F4B);
  static const Color clay700 = error;
  static const Color clay800 = Color(0xFF8A341F);
  static const Color clay900 = Color(0xFF5C2415);

  // Extra values.
  static const Color white = Color(0xFFFFFFFF);
  static const Color accentGold = accent;
  static const Color buttonBrown = primary;
  static const Color textBrown = primary;
  static const Color deepText = heading;
  static const Color background = page;
  static const Color softChip = inputFill;
  static const Color border = hairline;
  static const Color infoChipBg = inputFill;
  static const Color infoChipText = muted;
  static const Color orangeChipBg = warningTint;
  static const Color orangeChipText = warning;

  // Featured/hero gradient stops (walnut brand).
  static const Color heroGradientStart = primary;
  static const Color heroGradientEnd = accent;

  // Camera screen surface (dark walnut).
  static const Color cameraSurface = Color(0xFF2A1D14);

  // Soft shadow used on cards.
  static const Color cardShadow = shadow;

  // ---- Staff-app tokens (staff spec DESIGN TOKENS) ----
  // Aliases reuse the customer palette where the values are identical;
  // new literals exist only for values the staff spec adds.

  /// Card / table / sheet fill #FFFFFF (same as [white]).
  static const Color staffCard = white;

  /// Quiet surface: chips, photo placeholders, search field, disabled,
  /// table header fill #F7F4F0 (same as [cardTop]).
  static const Color staffQuiet = cardTop;

  /// Card/table border #DDD5CA.
  static const Color staffBorder = Color(0xFFDDD5CA);

  /// Hairline inside cards and between rows #EFE9E0.
  static const Color staffHairline = Color(0xFFEFE9E0);

  /// Table grid #E0D8CF (same as [hairline]).
  static const Color staffGrid = hairline;

  /// Input border inside the filter bar #E4DCD2.
  static const Color staffInputBorder = Color(0xFFE4DCD2);

  /// Label text #7A6B5E.
  static const Color staffLabel = Color(0xFF7A6B5E);

  /// Quiet text / placeholder #8A7C6F.
  static const Color staffQuietText = Color(0xFF8A7C6F);

  /// Placeholder icon #A79B8D.
  static const Color staffPlaceholderIcon = Color(0xFFA79B8D);

  /// Secondary body text inside cards #3B2E25.
  static const Color staffBodyStrong = Color(0xFF3B2E25);

  /// Secondary table text #4A3B30.
  static const Color staffTableText = Color(0xFF4A3B30);

  /// On-accent text #F6EEE0.
  static const Color staffOnAccent = Color(0xFFF6EEE0);

  /// App-bar subtitle #D9C8B6.
  static const Color staffAppBarSubtitle = Color(0xFFD9C8B6);

  /// Amber note set.
  static const Color staffAmberFill = Color(0xFFFFF7E8);
  static const Color staffAmberBorder = Color(0xFFE9D6B8);
  static const Color staffAmberText = Color(0xFF8A5207);

  /// Green (ok, collected, active warranty) set.
  static const Color staffOkFill = Color(0xFFF2F7F3);
  static const Color staffOkText = Color(0xFF3F6B4E);
  static const Color staffOkBorder = Color(0xFFCFE0D4);

  /// Red (late, refused, destructive) set.
  static const Color staffBadFill = Color(0xFFFCF1EE);
  static const Color staffBadText = Color(0xFF8C3A2B);
  static const Color staffBadBorder = Color(0xFFE7C9C1);

  /// Accent chip fill #F3EEE7 (text is [primary]).
  static const Color staffAccentChipFill = Color(0xFFF3EEE7);

  /// Blue chip set.
  static const Color staffBlueChipFill = Color(0xFFEEF2F7);
  static const Color staffBlueChipText = Color(0xFF3A4E6B);

  /// Action CTA + badge orange measured from the approved reference.
  static const Color staffCta = Color(0xFFC46A34);
  static const Color staffCtaPressed = Color(0xFFB0511F);
  static const Color staffBadgeOrangeFill = Color(0xFFFBEDE1);
  static const Color staffBadgeOrangeText = Color(0xFFB0511F);

  /// Selected table row fill #FAF5EE.
  static const Color staffSelectedFill = Color(0xFFFAF5EE);

  /// Timeline pending dot #C9BEB1.
  static const Color staffPendingDot = Color(0xFFC9BEB1);

  /// Dashed empty-signature border #C9BCA9.
  static const Color staffDashBorder = Color(0xFFC9BCA9);

  /// Bottom-sheet scrim rgba(42,29,20,0.32).
  static const Color staffSheetScrim = Color(0x522A1D14);

  /// Bottom-sheet shadow color rgba(42,29,20,0.18).
  static const Color staffSheetShadow = Color(0x2E2A1D14);

  /// Sheet close icon #5A524B.
  static const Color staffCloseIcon = Color(0xFF5A524B);

  /// Active tab fill inside a card #FCFAF7.
  static const Color staffTabActiveFill = Color(0xFFFCFAF7);
}

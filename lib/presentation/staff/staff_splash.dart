import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// أول frame في التطبيق: نفس شاشة الإقلاع بتاعة النظام بالحرف — نفس اللون،
/// ونفس مقاس ومكان العلم — عشان مفيش وميض بين الاتنين على أي جهاز.
///
/// المقاس مش من الشاشة: العلم بياخد ٣٤٪ من عرض الشاشة، وده نفس اللي بيطلع من
/// `splash_icon` بتاع Android 12 (علم ١٤٠dp جوه كانفس ٢٨٨dp على شاشة ٤١٢dp).
/// أي تغيير في واحد منهم لازم يتغيّر في التاني.
class StaffSplash extends StatelessWidget {
  const StaffSplash({super.key, this.dark});

  /// الوضع الليلي: خلفية غامقة والعلم الأبيض. `null` يعني اقراها من النظام.
  final bool? dark;

  static const lightMark = 'assets/brand/omran-mark@3x.png';
  static const darkMark = 'assets/brand/omran-mark-on-dark.png';

  @override
  Widget build(BuildContext context) {
    final isDark = dark ??
        MediaQuery.maybeOf(context)?.platformBrightness ==
            Brightness.dark;
    return ColoredBox(
      color: isDark ? AppColors.heading : AppColors.page,
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.34,
          child: Image.asset(
            isDark ? darkMark : lightMark,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

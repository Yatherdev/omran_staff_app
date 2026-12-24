import 'package:flutter_riverpod/flutter_riverpod.dart';

/// الدور اللي المدير بيعيشه دلوقتي. `null` = دوره هو.
///
/// الفجوة اللي بيحلها: المدير كان لازم يسجّل خروج ويدخل بحساب موظف عشان
/// يشوف التطبيق زي ما الموظف شايفه. دلوقتي بيختار الدور من «المزيد»
/// والتطبيق كله (التابات والشاشات) بيتحوّل لدور الموظف، وهو لسه داخل
/// بحسابه — فكل الأفعال مفتوحة له زي ما هي.
final actingRoleProvider = StateProvider<String?>((ref) => null);

/// اسم المساحة اللي بتظهر للمستخدم.
String actingAreaLabel(String area) => switch (area) {
      'employee' => 'موظف خدمة العملاء',
      'production' => 'الورشة',
      'resources' => 'المخزون',
      'manager' => 'المدير',
      _ => area,
    };

/// سطر يوصف المساحة — بيتكتب تحت الاسم في شاشة التبديل.
String actingAreaHint(String area) => switch (area) {
      'employee' => 'الطلبات، المعاينات، الفلوس، والمحادثات',
      'production' => 'أوامر التصنيع والمهام والمراحل',
      'resources' => 'الكتالوج والخامات والمصنّعين',
      'manager' => 'الداشبورد والفريق والتقارير',
      _ => '',
    };

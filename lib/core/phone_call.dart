// الاتصال بالعميل: تحويل الرقم لصيغة tel: وفتح تطبيق الاتصال.
//
// الفجوة اللي بيحلها: الرقم كان بيتعرض كنص في كذا شاشة، والموظف بيقعد
// ينقله بإيده أو يخرج من التطبيق. هنا زرار واحد موحّد في كل الشاشات.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../presentation/staff/staff_toast.dart';
import 'theme/theme.dart';

/// بيحوّل رقم مكتوب بأي شكل (مسافات، شرطات، أقواس) لصيغة tel: صالحة.
/// بيرجّع null لو مفيش أرقام في النص.
String? telUriFor(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty) return null;
  final hasPlus = trimmed.startsWith('+');
  final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return hasPlus ? '+$digits' : digits;
}

/// بيفتح تطبيق الاتصال على رقم العميل.
/// لو مفيش رقم مسجل بيقول للموظف بدل ما يفتح حاجة فاضية.
Future<void> dialCustomer(BuildContext context, String? rawPhone) async {
  final uri = telUriFor(rawPhone);
  if (uri == null) {
    staffToast(context, 'مفيش رقم مسجل للعميل', kind: StaffToastKind.error);
    return;
  }
  final opened = await launchUrl(Uri(scheme: 'tel', path: uri));
  if (!opened && context.mounted) {
    staffToast(context, 'مش قادر يفتح الاتصال على الجهاز ده',
        kind: StaffToastKind.error);
  }
}

/// زرار اتصال صغير موحّد. بيختفي لوحده لو مفيش رقم.
class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.phone, this.size = 18});

  final String? phone;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (telUriFor(phone) == null) return const SizedBox.shrink();
    return IconButton(
      onPressed: () => dialCustomer(context, phone),
      icon: Icon(Icons.call_outlined, size: size),
      color: AppColors.heading,
      tooltip: 'اتصل بالعميل',
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
    );
  }
}

// حالات اتجاه «الطابور»: تحميل، فراغ، خطأ، صلاحيات، نجاح إجراء.
//
// الفجوة اللي بتحلها: الحالة القديمة كانت بتقول «حصلت مشكلة» وخلاص.
// هنا كل حالة بتقول للموظف: إيه اللي حصل، وإيه اللي يعمله دلوقتي.

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/staff_controls.dart';
import 'd1_tokens.dart';

/// هيكل مشترك لكل الحالات: أيقونة + عنوان + سبب + إجراء واحد واضح.
class _D1State extends StatelessWidget {
  const _D1State({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
    this.tone = AppColors.staffPlaceholderIcon,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 34, color: tone),
            const SizedBox(height: 10),
            Text(title, style: t.s(15, FontWeight.w700, AppColors.heading), textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              message,
              style: t.s(12.5, FontWeight.w400, AppColors.staffLabel),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 14),
              StaffButton(label: action!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// تحميل: هيكل الشاشة نفسه (كروت فاضية) بدل سبينر في النص.
class D1Loading extends StatelessWidget {
  const D1Loading({super.key, this.rows = 4});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(D1.gutter),
      children: [
        for (var i = 0; i < rows; i++)
          Container(
            height: 86,
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.staffQuiet,
              borderRadius: BorderRadius.circular(D1.radius),
            ),
          ),
      ],
    );
  }
}

/// فراغ: بيقول إيه اللي هيحصل لما يوصل شغل.
class D1Empty extends StatelessWidget {
  const D1Empty({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => _D1State(
        icon: Icons.inbox_outlined,
        title: title,
        message: message,
        action: action,
        onAction: onAction,
      );
}

/// خطأ: بيقول السبب بلغة الموظف + زرار «جرّب تاني».
class D1Error extends StatelessWidget {
  const D1Error({
    super.key,
    required this.message,
    this.detail = '',
    this.onRetry,
    this.title = 'الشاشة ماجابتش البيانات',
  });

  final String message;

  /// السبب التقني الخام (وضع التطوير بس) — بيظهر تحت الرسالة العربية.
  final String detail;
  final VoidCallback? onRetry;
  final String title;

  @override
  Widget build(BuildContext context) => _D1State(
        icon: Icons.error_outline,
        tone: AppColors.staffBadText,
        title: title,
        message: detail.isEmpty ? message : '$message\n\n$detail',
        action: onRetry == null ? null : 'جرّب تاني',
        onAction: onRetry,
      );
}

/// صلاحيات: بيقول الزرار ليه مقفول ومين يفكّه — مش إخفاء صامت.
class D1NoPermission extends StatelessWidget {
  const D1NoPermission({
    super.key,
    required this.what,
    this.who = 'المدير',
  });

  final String what;
  final String who;

  @override
  Widget build(BuildContext context) => _D1State(
        icon: Icons.lock_outline,
        tone: AppColors.staffLabel,
        title: 'مش مسموحلك',
        message: '$what محتاج صلاحية. كلّم $who يفعّلها لك.',
      );
}

/// نجاح إجراء: بيقول إيه اللي حصل فعلًا وإيه الخطوة اللي بعده.
class D1Success extends StatelessWidget {
  const D1Success({
    super.key,
    required this.title,
    required this.message,
    this.next,
    this.onNext,
  });

  final String title;
  final String message;
  final String? next;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => _D1State(
        icon: Icons.check_circle_outline,
        tone: AppColors.staffOkText,
        title: title,
        message: message,
        action: next,
        onAction: onNext,
      );
}

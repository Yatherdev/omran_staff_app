import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, FunctionException, FunctionsHttpException;

import '../../core/staff_error_codes.dart';
import '../../core/theme/theme.dart';

// ---------------------------------------------------------------------------
// Glass toast — the app's single feedback channel for action results.
// Frosted walnut card, slides down from the top, auto-dismisses.
// ---------------------------------------------------------------------------

enum StaffToastKind { info, ok, error }

/// Shows a glass toast. Safe to call after awaits — uses the root overlay
/// so it survives route pushes and doesn't need a live Scaffold.
void staffToast(
  BuildContext context,
  String message, {
  StaffToastKind kind = StaffToastKind.info,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _StaffToastView(
      message: message,
      kind: kind,
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

void staffToastOk(BuildContext context, String message) =>
    staffToast(context, message, kind: StaffToastKind.ok);

/// Maps any thrown error to a short Arabic explanation and toasts it.
void staffToastError(BuildContext context, Object error) =>
    staffToast(context, staffErrorMessage(error), kind: StaffToastKind.error);

/// Human-readable Arabic message for the exceptions this app can hit.
String staffErrorMessage(Object error) {
  if (error is TimeoutException) {
    return 'السيرفر مش بيرد — اتأكد من النت وحاول تاني';
  }
  if (error is SocketException ||
      error is HandshakeException ||
      error is TlsException ||
      error is http.ClientException) {
    return 'مفيش اتصال بالإنترنت — اتأكد من الشبكة وحاول تاني';
  }
  // PostgrestException comes from the transitive postgrest package —
  // match by type name and read fields dynamically.
  if (error.runtimeType.toString() == 'PostgrestException') {
    final dyn = error as dynamic;
    final code = (dyn.code ?? '').toString();
    final msg = (dyn.message ?? '').toString();
    // أكواد المشروع الأول — نفس كلام تطبيق العميل بالحرف.
    final exact = kStaffErrorCodes[msg.trim()] ??
        kStaffErrorCodes[msg.trim().split('\n').first.trim()];
    if (exact != null) return exact;
    for (final entry in kStaffErrorCodes.entries) {
      if (msg.contains(entry.key)) return entry.value;
    }
    if (code == '23505' || msg.contains('duplicate')) {
      return 'البيانات دي موجودة قبل كده';
    }
    if (code == '42501' ||
        msg.contains('row-level security') ||
        msg.contains('permission')) {
      return 'مش مسموحلك تعمل العملية دي';
    }
    if (code == '23503') return 'في بيانات مرتبطة — مش ممكن الحذف';
    if (code == '23514' || code == '22023') {
      return 'البيانات المدخلة مش صحيحة — راجع الحقول';
    }
    if (code == 'PGRST116') return 'مش لاقي البيانات المطلوبة';
    // الكود الخام مبيوصلش للموظف أبدًا: خريطة، وبعدها رسالة عامة.
    return 'حصل خطأ من السيرفر — حاول تاني';
  }
  if (error is AuthException) {
    return 'تعذّر التحقق من الحساب — حاول تسجيل الدخول تاني';
  }
  if (error is FunctionsHttpException || error is FunctionException) {
    return 'الخدمة مش متاحة دلوقتي — حاول تاني بعد شوية';
  }
  if (error is FormatException) return 'البيانات الراجعة مش مفهومة';
  // أي استثناء تاني: رسالة عربية عامة، ممنوع نص إنجليزي أو كود خام للموظف.
  return 'حصلت مشكلة غير متوقعة — حاول تاني';
}

class _StaffToastView extends StatefulWidget {
  const _StaffToastView({
    required this.message,
    required this.kind,
    required this.onDone,
  });

  final String message;
  final StaffToastKind kind;
  final VoidCallback onDone;

  @override
  State<_StaffToastView> createState() => _StaffToastViewState();
}

class _StaffToastViewState extends State<_StaffToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.6),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    _c.forward();
    Future.delayed(
      Duration(milliseconds: widget.kind == StaffToastKind.error ? 4200 : 3200),
      () {
        if (!mounted) return;
        _c.reverse().then((_) => widget.onDone());
      },
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = switch (widget.kind) {
      StaffToastKind.error => (Icons.error_outline, AppColors.staffBadText),
      StaffToastKind.ok => (Icons.check_circle_outline, AppColors.staffOkText),
      StaffToastKind.info => (Icons.info_outline, AppColors.staffOnAccent),
    };
    final bg = switch (widget.kind) {
      StaffToastKind.error => const Color(0xE63A1F18),
      StaffToastKind.ok => const Color(0xE6342E22),
      StaffToastKind.info => const Color(0xE6342E22),
    };
    return PositionedDirectional(
      top: 0,
      start: 0,
      end: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Semantics(
            liveRegion: true,
            container: true,
            child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _fade,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0x2EFFFFFF),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x332A1D14),
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 18, color: accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.message,
                            style: StaffText.of(context).s(
                              13,
                              FontWeight.w600,
                              AppColors.staffOnAccent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

// اتجاه ١ — المحادثة: الرد في مكانه، وحالة العميل فوق.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../../data/auth_repository.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ChatScreen extends ConsumerStatefulWidget {
  const D1ChatScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1ChatScreen> createState() => _D1ChatScreenState();
}

class _D1ChatScreenState extends ConsumerState<D1ChatScreen> {
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send(String conversationId) async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await sendStaffMessage(conversationId: conversationId, body: body);
      _text.clear();
      ref.invalidate(requestConversationProvider(widget.orderId));
      if (mounted) staffToast(context, 'اتبعتت', kind: StaffToastKind.ok);
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final convo = ref.watch(requestConversationProvider(widget.orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المحادثة'),
      body: convo.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(requestConversationProvider(widget.orderId)),
        ),
        data: (m) {
          if (m == null) {
            return const D1Empty(
              title: 'مفيش محادثة',
              message: 'أول ما العميل يبعت رسالة هتظهر هنا.',
            );
          }
          final conversationId = '${m['id'] ?? ''}';
          final me = ref.watch(currentUserIdProvider);
          final messages = (m['messages'] as List?) ?? const [];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    // المحادثة رسايل نصية بس (قرار أحمد): أي رسالة مش نص —
                    // صورة أو ملف — مابتنزلش في الشاشة خالص، ومفيش مرفق
                    // بيتعرض حتى لو العميل بعته.
                    for (final r in messages)
                      if (r is Map && _isTextMessage(r)) ...[
                        _Bubble(
                          body: (r['body'] ?? '').toString(),
                          fromStaff: me != null && '${r['sender_id'] ?? ''}' == me,
                        ),
                        const SizedBox(height: 8),
                      ],
                    if (messages.isEmpty)
                      const D1Empty(title: 'مفيش رسايل', message: 'ابعت أول رسالة.'),
                  ],
                ),
              ),
              // صندوق واحد للكتابة: الكارت والحدود حواليه بدل صندوق جوه صندوق.
              Container(
                margin: const EdgeInsets.fromLTRB(D1.gutter, 0, D1.gutter, 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.staffCard,
                  border: Border.all(color: AppColors.staffBorder),
                  borderRadius: BorderRadius.circular(10),
                ),
                // ثيم الحقول في التطبيق بيرسم إطار وخلفية جوه أي TextField؛
                // هنا عايزين صندوق واحد بس، فالحدود بتاعتنا وثيم الحقل ملغي.
                child: Theme(
                  data: Theme.of(context).copyWith(
                    inputDecorationTheme: const InputDecorationTheme(
                      border: InputBorder.none,
                      filled: false,
                      isDense: true,
                    ),
                  ),
                  child: TextField(
                    controller: _text,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(conversationId),
                    decoration: const InputDecoration.collapsed(
                      hintText: 'اكتب ردك للعميل…',
                    ),
                    style: StaffText.of(context).cardBody,
                  ),
                ),
              ),
              D1NextAction(
                action: 'رد على العميل',
                reason: 'العميل مستني رد',
                cta: _sending ? 'بيبعت…' : 'ابعت',
                onPressed: _sending || conversationId.isEmpty
                    ? null
                    : () => _send(conversationId),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// رسالة نصية بحاجة تتعرض: النوع «text» (أو فاضي) والنص مش فاضي.
/// أي مرفق/صورة بتتخطى.
bool _isTextMessage(Map r) {
  final kind = '${r['kind'] ?? 'text'}'.trim();
  if (kind.isNotEmpty && kind != 'text') return false;
  return '${r['body'] ?? ''}'.trim().isNotEmpty;
}

/// فقاعة رسالة: رسايل الفريق على ناحية، ورسايل العميل على الناحية التانية.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.body, required this.fromStaff});

  final String body;
  final bool fromStaff;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    return Align(
      alignment: fromStaff ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          // رسالة الفريق بلون عمران الغامق ورسالة العميل فاتحة — الفرق يبان
          // من غير ما الموظف يقرا.
          color: fromStaff ? AppColors.primary : AppColors.staffCard,
          border: fromStaff ? null : Border.all(color: AppColors.staffBorder),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          body,
          style: fromStaff
              ? t.s(13.5, FontWeight.w400, AppColors.staffOnAccent)
              : t.cardBody,
        ),
      ),
    );
  }
}

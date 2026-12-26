// اتجاه ١ — المحادثة: الرد في مكانه، وحالة العميل فوق.

import 'dart:async';
import 'dart:math';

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

/// محادثة الطلب أو المحادثة العامة «كلمنا من غير طلب».
///
/// [orderId] لمحادثة الطلب (بتتعمل لو مش موجودة)، و[conversationId] للمحادثة
/// العامة اللي مالهاش طلب — الصف في قايمة المحادثات بيفتح الاتنين.
class D1ChatScreen extends ConsumerStatefulWidget {
  const D1ChatScreen({super.key, this.orderId, this.conversationId})
      : assert(orderId != null || conversationId != null,
            'لازم orderId أو conversationId');

  final String? orderId;
  final String? conversationId;

  @override
  ConsumerState<D1ChatScreen> createState() => _D1ChatScreenState();
}

class _D1ChatScreenState extends ConsumerState<D1ChatScreen>
    with WidgetsBindingObserver {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  /// مفتاح الرسالة الواحدة: بيتولد مرة، بيتعاد استخدامه لو الإرسال فشل،
  /// وبيتصفّر بعد النجاح — فضغطة مرتين أو إعادة محاولة ما بيعملوش رسالتين.
  String? _clientMsgId;

  /// عدد الرسايل اللي اتعلمت مقروء عند آخر نداء.
  int _markedReadCount = -1;

  /// عدد الرسايل المعروضة — لما يزيد بننزل على آخر رسالة.
  int _shownCount = -1;

  /// محادثة الطلب بتتقري بالطلب (وتتعمل لو مش موجودة)، والعامة بالمعرف.
  FutureProvider<Map<String, dynamic>?> get _conversation =>
      widget.conversationId != null
          ? generalConversationProvider(widget.conversationId!)
          : requestConversationProvider(widget.orderId!);

  void _invalidate() => ref.invalidate(_conversation);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// رجوع من الخلفية: realtime بيقطع وهو في الخلفية، فبنقرا من جديد.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _markedReadCount = -1;
      _invalidate();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// رسايل العميل اللي لسه مقروءتش بتتعلّم مقروءة أول ما الشاشة تعرضها،
  /// ومع كل رسالة جديدة توصل وهي مفتوحة.
  Future<void> _markReadIfNeeded(
    String conversationId,
    List messages,
  ) async {
    final me = ref.read(currentUserIdProvider);
    final hasUnread = messages.any((r) =>
        r is Map &&
        r['read_at'] == null &&
        r['internal'] != true &&
        '${r['sender_id'] ?? ''}' != me &&
        _isTextMessage(r));
    if (!hasUnread || _markedReadCount == messages.length) return;
    _markedReadCount = messages.length;
    try {
      await staffMarkConversationRead(conversationId);
      if (!mounted) return;
      _invalidate();
    } catch (_) {
      // القراءة مش أكشن حرج: الرسالة بتفضل زي ما هي، والعدّاد بيتظبط لاحقًا.
      _markedReadCount = -1;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send(String conversationId) async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    final clientMsgId = _clientMsgId ??= _newClientMsgId();
    try {
      // بنبعت بالـRPC (idempotent) مش بإدخال مباشر: إدخال مباشر كان بيسمح
      // برسالتين لو الإرسال اتأخر واتعاد، وبيتخطى فحوصات القاعدة.
      await staffSendChatMessage(
        conversationId: conversationId,
        body: body,
        internal: false,
        clientMsgId: clientMsgId,
      );
      _clientMsgId = null;
      _text.clear();
      _invalidate();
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
    final convo = ref.watch(_conversation);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المحادثة'),
      body: convo.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: _invalidate,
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
          if (messages.length != _shownCount) {
            _shownCount = messages.length;
            _scrollToBottom();
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_markReadIfNeeded(conversationId, messages));
          });
          return Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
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

  /// رسالة نصية بحاجة تتعرض: النوع «text» (أو فاضي) والنص مش فاضي.
  /// أي مرفق/صورة بتتخطى.
  static bool _isTextMessage(Map r) {
    final kind = '${r['kind'] ?? 'text'}'.trim();
    if (kind.isNotEmpty && kind != 'text') return false;
    return '${r['body'] ?? ''}'.trim().isNotEmpty;
  }

  /// uuid v4 بسيط من غير أي حزمة زيادة (p_client_msg_id في send_chat_message).
  static String _newClientMsgId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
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

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../widgets/app_image.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_metrics.dart';
import '../staff_progressive.dart';
import '../staff_photo_gallery.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_order_screens.dart';
import 'employee_repository.dart';
import 'employee_review_replies_screen.dart';
import '../../../core/num_parse.dart';

part 'employee_comm_conversations.dart';
part 'employee_comm_complaints.dart';
part 'employee_comm_notifications.dart';

// ---------------------------------------------------------------------------
// E-21 المحادثة
// ---------------------------------------------------------------------------

/// مرفق الرسالة: الصورة بتتعرض وبتتفتح بالحجم الكامل، والملف بيتفتح بره التطبيق.
class _ChatAttachment extends ConsumerWidget {
  const _ChatAttachment({required this.path, required this.kind});

  final String path;
  final String kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(
      staffSignedUrlProvider(staffPhotoKey('chat-media', path)),
    );
    return url.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (_, __) => Text(
        'مش قادرين نفتح المرفق',
        style: StaffText.of(context).cardKey,
      ),
      data: (link) => kind == 'image'
          ? Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StaffPhotoViewerScreen(
                      paths: [path],
                      bucket: 'chat-media',
                      initialIndex: 0,
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 160,
                    width: 200,
                    child: AppImage(url: link, memCacheWidth: 480),
                  ),
                ),
              ),
            )
          : TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(link),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.attach_file, size: 16),
              label: const Text('افتح الملف'),
            ),
    );
  }
}

class EmployeeChatScreen extends ConsumerStatefulWidget {
  const EmployeeChatScreen({super.key, this.orderId, this.conversationId})
      : assert(orderId != null || conversationId != null);

  /// محادثة الطلب (type='request').
  final String? orderId;

  /// محادثة عامة من غير طلب (type='general').
  final String? conversationId;

  @override
  ConsumerState<EmployeeChatScreen> createState() => _EmployeeChatScreenState();
}

class _EmployeeChatScreenState extends ConsumerState<EmployeeChatScreen>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  bool _internal = false;
  bool _busy = false;
  bool _markedRead = false;

  /// مفتاح الرسالة الواحدة: بيتولد مرة وبيتعاد استخدامه لو الإرسال فشل،
  /// فالضغط مرتين ما يعملش رسالتين.
  String? _pendingMsgId;
  String? _pendingFileMsgId;

  /// المحادثة العامة بتتقري بالمعرف مباشرة، ومحادثة الطلب بالطلب.
  Future<Map<String, dynamic>?> _conversation() => widget.conversationId != null
      ? ref.read(generalConversationProvider(widget.conversationId!).future)
      : ref.read(requestConversationProvider(widget.orderId!).future);

  void _invalidateConversation() {
    if (widget.conversationId != null) {
      ref.invalidate(generalConversationProvider(widget.conversationId!));
    } else {
      ref.invalidate(requestConversationProvider(widget.orderId!));
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// رجوع من الخلفية: بنقرا المحادثة من جديد (مفيش push في التطبيق).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _invalidateConversation();
      ref.invalidate(employeeConversationsProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    super.dispose();
  }

  Future<void> _closeConversation(String? conversationId) async {
    if (conversationId == null) return;
    try {
      await staffCloseConversation(conversationId);
      _invalidateConversation();
      if (mounted) {
        staffToast(context, 'اتقفلت المحادثة — العميل يقدر يقيّم دلوقتي',
            kind: StaffToastKind.ok);
      }
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty || _busy) return;
    setState(() => _busy = true);
    final clientMsgId =
        _pendingMsgId ??= 'staff-${DateTime.now().microsecondsSinceEpoch}';
    try {
      final conv =
          await _conversation();
      if (conv == null) return;
      await staffSendChatMessage(
        conversationId: conv['id'].toString(),
        body: body,
        internal: _internal,
        clientMsgId: clientMsgId,
      );
      _pendingMsgId = null;
      _input.clear();
      _invalidateConversation();
      ref.invalidate(employeeConversationsProvider);
    } catch (e) {
      // الفشل بيبان للموظف بدل ما يفضل ساكت، والمفتاح بيتعاد استخدامه.
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// إرسال صورة أو ملف في نفس محادثة الطلب: نفس bucket العميل
  /// (chat-media) ونفس مسار التخزين <conversation_id>/<uuid>.<ext>.
  Future<void> _sendFile(File file, {required String kind}) async {
    setState(() => _busy = true);
    final clientMsgId =
        _pendingFileMsgId ??= 'staff-${DateTime.now().microsecondsSinceEpoch}';
    try {
      final conv =
          await _conversation();
      if (conv == null) return;
      final conversationId = conv['id'].toString();
      final ext = file.path.split('.').last;
      final path = await staffUploadChatMedia(
        conversationId: conversationId,
        clientMsgId: clientMsgId,
        file: file,
        ext: ext,
      );
      await staffSendChatMessage(
        conversationId: conversationId,
        internal: _internal,
        clientMsgId: clientMsgId,
        kind: kind,
        mediaPath: path,
      );
      _pendingFileMsgId = null;
      _invalidateConversation();
      ref.invalidate(employeeConversationsProvider);
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final x = await ImagePicker()
          .pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (x == null) return;
      await _sendFile(File(x.path), kind: 'image');
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  Future<void> _pickFile() async {
    try {
      final r = await FilePicker.pickFiles(withData: false);
      final path = r?.files.single.path;
      if (path == null) return;
      await _sendFile(File(path), kind: 'file');
    } catch (e) {
      if (mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  /// أول ما المحادثة تفتح: رسايل العميل بتتعلّم مقروءة، والعدّاد بيتصفّر.
  Future<void> _markReadOnce(String conversationId) async {
    if (_markedRead) return;
    _markedRead = true;
    try {
      await staffMarkConversationRead(conversationId);
      ref.invalidate(employeeConversationsProvider);
    } catch (_) {
      _markedRead = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final conv = widget.conversationId != null
        ? ref.watch(generalConversationProvider(widget.conversationId!))
        : ref.watch(requestConversationProvider(widget.orderId!));
    final detail = widget.orderId == null
        ? null
        : ref.watch(employeeOrderDetailProvider(widget.orderId!)).valueOrNull;
    final o = detail?.order;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'المحادثة',
        subtitle: widget.orderId == null
            ? 'استفسار عام'
            : (o == null ? '' : '${o.orderNumber} · ${o.customerName} · طلب'),
        onClose: () => Navigator.of(context).maybePop(),
        actions: [
          if (conv.valueOrNull?['status'] != 'closed')
            StaffIconButton(
              icon: Icons.lock_outline,
              onTap: () => _closeConversation(
                  conv.valueOrNull?['id'] as String?),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => Container(
          color: AppColors.page,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                  maxWidth: StaffMetrics.contentList),
              child: Padding(
                padding: StaffMetrics.bodyPadding(
                    StaffBreakpoints.ofWidth(constraints.maxWidth)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (numOrNull(conv.valueOrNull?['rating']) != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: StaffNote(
                          kind: StaffNoteKind.green,
                          text:
                              'تقييم العميل: ${conv.valueOrNull!['rating']} / ٥',
                        ),
                      ),
                    Expanded(
                      child: conv.when(
                        loading: () => const Center(
                            child: CircularProgressIndicator()),
                        error: (e, __) => StaffErrorState(
                          message: staffErrorMessage(e),
                          onRetry: _invalidateConversation,
                        ),
                        data: (c) => ListView.builder(
                          reverse: true,
                          itemCount:
                              ((c?['messages'] as List?) ?? const [])
                                  .length,
                          itemBuilder: (_, i) {
                            final msgs =
                                c?['messages'] as List? ?? const [];
                            final m = msgs[msgs.length - 1 - i] as Map;
                            // مين اللي بعت — مش هل الرسالة داخلية.
                            final me = ref.watch(currentUserIdProvider);
                            final mine = m['sender_id'] != null &&
                                me != null &&
                                m['sender_id'] == me;
                            final isInternal = m['internal'] == true;
                            final convId = c?['id'] as String?;
                            if (!_markedRead &&
                                msgs.isNotEmpty &&
                                convId != null) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                _markReadOnce(convId);
                              });
                            }
                            return Align(
                              alignment: mine
                                  ? Alignment.centerLeft
                                  : Alignment.centerRight,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: mine
                                      ? AppColors.staffAccentChipFill
                                      : AppColors.staffQuiet,
                                  borderRadius:
                                      BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    if (isInternal)
                                      Text('داخلية · مش بتوصل للعميل',
                                          style: TextStyle(
                                              fontFamily:
                                                  'IBMPlexSansArabic',
                                              fontSize: context.sizes.f(10),
                                              color: AppColors
                                                  .staffAmberText)),
                                    if (m['media_path'] != null)
                                      _ChatAttachment(
                                        path: m['media_path'].toString(),
                                        kind: m['kind']?.toString() ?? 'file',
                                      ),
                                    if ((m['body']?.toString() ?? '')
                                        .trim()
                                        .isNotEmpty)
                                      Text(m['body'].toString(),
                                          style: StaffText.of(context).cardBody),
                                    Text(
                                      formatTimeAr(m['created_at']?.toString()),
                                      style: StaffText.of(context).timelineTime,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        StaffIconButton(
                          icon: Icons.camera_alt_outlined,
                          onTap: _busy ? () {} : _pickImage,
                          color: AppColors.primary,
                          fill: AppColors.staffAccentChipFill,
                        ),
                        const SizedBox(width: 8),
                        StaffIconButton(
                          icon: Icons.attach_file,
                          onTap: _busy ? () {} : _pickFile,
                          color: AppColors.primary,
                          fill: AppColors.staffAccentChipFill,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _input,
                            style: StaffText.of(context).cardBody,
                            decoration:
                                const InputDecoration(hintText: 'اكتب رد…'),
                            onSubmitted: (_) => _send(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StaffChip(
                          label: 'داخلية',
                          selected: _internal,
                          onTap: () =>
                              setState(() => _internal = !_internal),
                        ),
                        const SizedBox(width: 8),
                        StaffButton(
                          label: 'إرسال',
                          expand: false,
                          onPressed: _busy ? null : _send,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
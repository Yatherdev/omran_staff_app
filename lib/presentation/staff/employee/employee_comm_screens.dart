import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_metrics.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'employee_order_screens.dart';
import 'employee_repository.dart';


// ---------------------------------------------------------------------------
// E-21 المحادثة
// ---------------------------------------------------------------------------

class EmployeeChatScreen extends ConsumerStatefulWidget {
  const EmployeeChatScreen({super.key, required this.orderId});
  final String orderId;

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// رجوع من الخلفية: بنقرا المحادثة من جديد (مفيش push في التطبيق).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(requestConversationProvider(widget.orderId));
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
      await Supabase.instance.client.rpc('close_conversation', params: {
        'p_conversation_id': conversationId,
        'p_reason': null,
      }).timeout(const Duration(seconds: 20));
      ref.invalidate(requestConversationProvider(widget.orderId));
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
          await ref.read(requestConversationProvider(widget.orderId).future);
      if (conv == null) return;
      await Supabase.instance.client.rpc('send_chat_message', params: {
        'p_conversation_id': conv['id'],
        'p_body': body,
        'p_internal': _internal,
        'p_client_msg_id': clientMsgId,
      }).timeout(const Duration(seconds: 20));
      _pendingMsgId = null;
      _input.clear();
      ref.invalidate(requestConversationProvider(widget.orderId));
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
          await ref.read(requestConversationProvider(widget.orderId).future);
      if (conv == null) return;
      final conversationId = conv['id'].toString();
      final ext = file.path.split('.').last;
      final path = '$conversationId/$clientMsgId.$ext';
      await Supabase.instance.client.storage
          .from('chat-media')
          .upload(path, file,
              fileOptions: const FileOptions(upsert: false))
          .timeout(const Duration(seconds: 40));
      await Supabase.instance.client.rpc('send_chat_message', params: {
        'p_conversation_id': conversationId,
        'p_body': null,
        'p_kind': kind,
        'p_media_path': path,
        'p_client_msg_id': clientMsgId,
      }).timeout(const Duration(seconds: 20));
      _pendingFileMsgId = null;
      ref.invalidate(requestConversationProvider(widget.orderId));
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
      await Supabase.instance.client
          .rpc('mark_conversation_read',
              params: {'p_conversation_id': conversationId})
          .timeout(const Duration(seconds: 20));
      ref.invalidate(employeeConversationsProvider);
    } catch (_) {
      _markedRead = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final conv = ref.watch(requestConversationProvider(widget.orderId));
    final detail = ref.watch(employeeOrderDetailProvider(widget.orderId)).valueOrNull;
    final o = detail?.order;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'المحادثة',
        subtitle: o == null ? '' : '${o.orderNumber} · ${o.customerName} · طلب',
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
                    if ((conv.valueOrNull?['rating'] as num?) != null)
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
                        error: (_, __) => StaffErrorState(
                          message: 'حصل خطأ في تحميل المحادثة',
                          onRetry: () => ref.invalidate(
                              requestConversationProvider(widget.orderId)),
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
                            final mine = m['sender_id'] != null &&
                                m['sender_id'] ==
                                    Supabase.instance.client.auth.currentUser
                                        ?.id;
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
                                      Text(
                                        m['kind'] == 'image'
                                            ? 'صورة مرفقة'
                                            : 'ملف مرفق',
                                        style: StaffText.of(context).cardKey,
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

// ---------------------------------------------------------------------------
// E-24 المحادثات
// ---------------------------------------------------------------------------

class EmployeeConversationsScreen extends ConsumerStatefulWidget {
  const EmployeeConversationsScreen({super.key});

  @override
  ConsumerState<EmployeeConversationsScreen> createState() =>
      _EmployeeConversationsScreenState();
}

class _EmployeeConversationsScreenState
    extends ConsumerState<EmployeeConversationsScreen> {
  /// فلتر «محتاجة رد»: المحادثات اللي فيها رسايل عميل لسه مقروءتش.
  bool _needsReplyOnly = false;

  @override
  Widget build(BuildContext context) {
    final convs = ref.watch(employeeConversationsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: convs,
      title: 'المحادثات',
      subtitle: 'محادثات الطلبات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(employeeConversationsProvider),
      onRefresh: () async {
        ref.invalidate(employeeConversationsProvider);
        await ref.read(employeeConversationsProvider.future);
      },
      children: (list) {
        final needsReply = [
          for (final c in list)
            if (((c['unread'] as int?) ?? 0) > 0) c,
        ];
        final shown = _needsReplyOnly ? needsReply : list;
        return [
          // الفلاتر على اليمين، وترتيب القايمة على الشمال.
          Row(
            children: [
              _ConversationFilter(
                label: '${toArabicDigits('${list.length}')} محادثات',
                selected: !_needsReplyOnly,
                onTap: () => setState(() => _needsReplyOnly = false),
              ),
              const SizedBox(width: 8),
              _ConversationFilter(
                label: '${toArabicDigits('${needsReply.length}')} محتاجة رد',
                selected: _needsReplyOnly,
                onTap: () => setState(() => _needsReplyOnly = true),
              ),
              const Spacer(),
              Text('مرتّبة بالأحدث', style: StaffText.of(context).timelineTime),
            ],
          ),
          if (shown.isEmpty)
            StaffEmptyState(
              title: _needsReplyOnly
                  ? 'مفيش محادثة محتاجة رد'
                  : 'مفيش محادثات',
            )
          else
            for (final c in shown) _OrderConversationCard(row: c),
        ];
      },
    );
  }
}

/// صف محادثة واحدة = طلب واحد: اسم الطلب، رقمه، العميل، الخبير، آخر رسالة،
/// وعدد رسايل العميل اللي لسه مقروءتش.
class _OrderConversationCard extends StatelessWidget {
  const _OrderConversationCard({required this.row});

  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final unread = (row['unread'] as int?) ?? 0;
    final closed = row['status'] == 'closed';
    final orderNo = row['order_number']?.toString() ?? '';
    final customer = (row['customer_name'] as String?)?.trim();
    final expert = (row['expert_name'] as String?)?.trim();
    final last = (row['last_body'] as String?)?.trim() ?? '';
    final lastKind = row['last_kind']?.toString();

    final lastText = last.isNotEmpty
        ? last
        : lastKind == 'image'
            ? 'صورة'
            : lastKind == 'file'
                ? 'ملف'
                : 'لسه مفيش رسايل';

    return StaffCard(
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EmployeeChatScreen(
              orderId: row['request_id'].toString(),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          row['order_title']?.toString() ?? 'طلب',
                          style: StaffText.of(context).cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StaffStatusChip(
                        label: closed ? 'مغلقة' : 'مفتوحة',
                        tone: closed
                            ? StaffChipTone.neutral
                            : StaffChipTone.amber,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      conversationTimeLabel(row['last_at']?.toString()),
                      style: StaffText.of(context).timelineTime,
                    ),
                    if (unread > 0) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.staffCta,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          toArabicDigits('$unread'),
                          style: StaffText.of(context).statusChip.copyWith(
                            color: AppColors.staffOnAccent,
                            fontSize: context.sizes.f(10),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                StaffLtrText(orderNo, style: StaffText.of(context).tableCode),
                Text(' · العميل ', style: StaffText.of(context).cardKey),
                Flexible(
                  child: Text(
                    customer ?? '—',
                    style: StaffText.of(context).tableName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              lastText,
              style: StaffText.of(context).cardBody,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 14,
                  color: AppColors.staffQuietText,
                ),
                const SizedBox(width: 4),
                Text(
                  expert == null ? 'الخبير: لسه محدش اتعيّن' : 'الخبير: $expert',
                  style: StaffText.of(context).timelineTime,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// وقت المحادثة: الساعة لو النهاردة، «أمس»، وإلا اليوم والشهر.
String conversationTimeLabel(String? iso) {
  final d = DateTime.tryParse(iso ?? '')?.toLocal();
  if (d == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return formatTimeAr(iso);
  if (diff == 1) return 'أمس';
  const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  return toArabicDigits('${d.day} ${months[d.month - 1]}');
}

// ---------------------------------------------------------------------------
// E-22 / E-23 الشكاوى
// ---------------------------------------------------------------------------

class EmployeeComplaintsScreen extends ConsumerWidget {
  const EmployeeComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaints = ref.watch(employeeComplaintsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: complaints,
      title: 'المشاكل والشكاوى',
      subtitle: 'شكاوى الطلبات',
      loadingRows: 4,
      onRetry: () => ref.invalidate(employeeComplaintsProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} شكاوى', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش شكاوى')
          else
            for (final c in list)
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StaffLtrText(c['order_number']?.toString() ?? '—',
                            style: StaffText.of(context).tableCode),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(c['kind']?.toString() ?? '',
                              style: StaffText.of(context).tableName,
                              overflow: TextOverflow.ellipsis),
                        ),
                        StaffStatusChip(
                          label: c['status']?.toString() ?? '',
                          tone: c['status'] == 'open'
                              ? StaffChipTone.red
                              : c['status'] == 'resolved'
                                  ? StaffChipTone.green
                                  : StaffChipTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(c['description']?.toString() ?? '',
                        style: StaffText.of(context).cardBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    if ((c['staff_note'] as String?)?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 6),
                      Text('ردّك: ${c['staff_note']}', style: StaffText.of(context).cardKey),
                    ],
                    if (c['status'] != 'closed') ...[
                      const SizedBox(height: 10),
                      StaffButtonRow(children: [
                        Expanded(
                          child: StaffButton(
                            label: 'قيد المعالجة',
                            kind: StaffButtonKind.secondary,
                            onPressed: c['status'] == 'in_progress'
                                ? null
                                : () =>
                                    _updateComplaint(context, ref, c, 'in_progress'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StaffButton(
                            label: 'اتحلّت',
                            onPressed: () =>
                                _updateComplaint(context, ref, c, 'resolved'),
                          ),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
      ],
    );
  }

  static void _noop() {}
}

/// تحديث شكوى: بيسأل على رد مكتوب (إجباري عند الحل) وبينادي الـ RPC.
Future<void> _updateComplaint(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> c,
  String status,
) async {
  final note = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(switch (status) {
        'in_progress' => 'ابدأ المعالجة',
        'resolved' => 'اعتبرها اتحلّت',
        _ => 'تحديث الشكوى',
      }),
      content: TextField(
        controller: note,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'اكتب للعميل إيه اللي اتعمل — إجباري لو بتحلها',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('تأكيد'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await Supabase.instance.client.rpc('staff_update_complaint', params: {
      'p_complaint_id': c['id'],
      'p_status': status,
      'p_note': note.text.trim().isEmpty ? null : note.text.trim(),
    }).timeout(const Duration(seconds: 20));
    ref.invalidate(employeeComplaintsProvider);
    if (context.mounted) {
      staffToast(context, 'اتحدّثت الشكوى', kind: StaffToastKind.ok);
    }
  } catch (e) {
    if (context.mounted) {
      staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
    }
  }
}

// ---------------------------------------------------------------------------
// E-25 العميل
// ---------------------------------------------------------------------------

class EmployeeCustomerScreen extends ConsumerWidget {
  const EmployeeCustomerScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    final o = detail.valueOrNull?.order;
    return StaffAsyncScaffold<EmployeeOrderDetail>(
      value: detail,
      title: 'العميل',
      subtitle: o?.customerName ?? '',
      loadingRows: 3,
      children: (d) => [
          StaffKeyValueCard(
            title: 'العميل',
            rows: [
              StaffKeyValue(label: 'الاسم', value: d.order.customerName),
              StaffKeyValue(label: 'الموبايل', value: d.phone),
              StaffKeyValue(label: 'المدينة', value: d.order.areaText),
              const StaffKeyValue(
                  label: 'طلبات سابقة', value: '—'),
            ],
          ),
          const SizedBox(height: 16),
          StaffButton(
            label: 'افتح المحادثة',
            kind: StaffButtonKind.secondary,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => EmployeeChatScreen(orderId: orderId),
            )),
          ),
      ],
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// E-26 الإشعارات
// ---------------------------------------------------------------------------

class EmployeeNotificationsScreen extends ConsumerStatefulWidget {
  const EmployeeNotificationsScreen({super.key});

  @override
  ConsumerState<EmployeeNotificationsScreen> createState() =>
      _EmployeeNotificationsScreenState();
}

class _EmployeeNotificationsScreenState
    extends ConsumerState<EmployeeNotificationsScreen>
    with WidgetsBindingObserver {
  bool _marked = false;

  /// رجوع من الخلفية: الإشعارات محلية، فبنقرا الجدول من جديد.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(employeeNotificationsProvider);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _markAll(List<Map<String, dynamic>> list) async {
    if (_marked) return;
    final unread = [
      for (final n in list)
        if (n['read_at'] == null) n['id'] as String,
    ];
    if (unread.isEmpty) return;
    _marked = true;
    try {
      await Supabase.instance.client
          .rpc('mark_notifications_read', params: {'p_ids': unread})
          .timeout(const Duration(seconds: 20));
      if (mounted) ref.invalidate(employeeNotificationsProvider);
    } catch (_) {
      _marked = false; // نحاول تاني في المرة الجاية
    }
  }

  Future<void> _open(Map<String, dynamic> n) async {
    final payload = (n['payload'] as Map?) ?? const {};
    final requestId = payload['request_id'] as String?;
    if (requestId == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EmployeeOrderHubScreen(orderId: requestId),
      ),
    );
    if (mounted) ref.invalidate(employeeNotificationsProvider);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(employeeNotificationsProvider, (_, next) {
      final list = next.valueOrNull;
      if (list != null && list.isNotEmpty) _markAll(list);
    });
    final notifs = ref.watch(employeeNotificationsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: notifs,
      title: 'الإشعارات',
      subtitle: 'إشعاراتي',
      loadingRows: 4,
      onRetry: () => ref.invalidate(employeeNotificationsProvider),
      onRefresh: () async {
        ref.invalidate(employeeNotificationsProvider);
        await ref.read(employeeNotificationsProvider.future);
      },
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.where((n) => n['read_at'] == null).length} جديدة', true),
            (' · ${list.length} إجمالي', false),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش إشعارات')
          else
            for (final n in list)
              StaffCard(
                child: InkWell(
                  onTap: () => _open(n),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ((n['payload'] as Map?)?['title_ar']
                                          as String?) ??
                                  'تحديث على طلب',
                              style: StaffText.of(context).cardTitle,
                            ),
                          ),
                          if (n['read_at'] == null)
                            const StaffStatusChip(
                                label: 'جديدة', tone: StaffChipTone.amber),
                        ],
                      ),
                      if (((n['payload'] as Map?)?['body_ar'] as String?)
                              ?.isNotEmpty ??
                          false) ...[
                        const SizedBox(height: 4),
                        Text(
                          (n['payload'] as Map)['body_ar'] as String,
                          style: StaffText.of(context).cardBody,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// E-25 صندوق المهام
// ---------------------------------------------------------------------------

String _taskTypeAr(String? t) => switch (t) {
      'new_request' => 'طلب جديد',
      'payment_proof' => 'إثبات دفع',
      'chat_message' => 'رسالة عميل',
      'complaint_opened' => 'شكوى',
      'booking_requested' => 'حجز',
      'contract_signed' => 'عقد متوقّع',
      'delivery_rated' => 'تقييم تسليم',
      'change_answered' => 'رد على تعديل',
      'delivery_done' => 'تسليم',
      'quote_accepted' => 'العميل قبل العرض',
      _ => 'مهمة',
    };

class EmployeeTasksScreen extends ConsumerWidget {
  const EmployeeTasksScreen({super.key});

  Future<void> _close(
      BuildContext context, WidgetRef ref, String taskId) async {
    try {
      await Supabase.instance.client
          .rpc('staff_close_task', params: {'p_task_id': taskId})
          .timeout(const Duration(seconds: 20));
      ref.invalidate(employeeTasksProvider);
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeTasksProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: async,
      title: 'المهام',
      subtitle: 'شغلك اللي محتاج إجراء',
      loadingRows: 4,
      onRetry: () => ref.invalidate(employeeTasksProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} مهمة مفتوحة', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش مهام — تمام')
          else
            for (final t in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StaffCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t['title']?.toString() ?? 'مهمة',
                              style: StaffText.of(context).cardTitle,
                            ),
                          ),
                          StaffStatusChip(
                            label: _taskTypeAr(t['type'] as String?),
                            tone: t['priority'] == 'high'
                                ? StaffChipTone.red
                                : StaffChipTone.neutral,
                          ),
                        ],
                      ),
                      if (t['due_at'] != null) ...[
                        const SizedBox(height: 4),
                        Text('مستحقة: ${t['due_at']}',
                            style: StaffText.of(context).timelineTime),
                      ],
                      const SizedBox(height: 8),
                      StaffButtonRow(children: [
                        if (t['request_id'] != null)
                          Expanded(
                            child: StaffButton(
                              label: 'افتح الطلب',
                              kind: StaffButtonKind.secondary,
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => EmployeeOrderHubScreen(
                                      orderId: t['request_id'] as String),
                                ),
                              ),
                            ),
                          ),
                        if (t['request_id'] != null)
                          const SizedBox(width: 8),
                        Expanded(
                          child: StaffButton(
                            label: 'تم',
                            kind: StaffButtonKind.tertiary,
                            onPressed: () =>
                                _close(context, ref, t['id'] as String),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
      ],
    );
  }
}

/// فلتر المحادثات: المختار كريمي بحد رفيع، والتاني لمحة رملي هادية.
class _ConversationFilter extends StatelessWidget {
  const _ConversationFilter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.staffCard : AppColors.staffAmberFill,
      borderRadius: BorderRadius.circular(StaffMetrics.radiusStatusChip),
      child: InkWell(
        borderRadius: BorderRadius.circular(StaffMetrics.radiusStatusChip),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(StaffMetrics.radiusStatusChip),
            border: Border.all(
              color: selected
                  ? AppColors.staffBorder
                  : AppColors.staffAmberBorder,
            ),
          ),
          child: Text(
            label,
            style: StaffText.of(context).filterChip.copyWith(
              color: selected
                  ? AppColors.heading
                  : AppColors.staffAmberText,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

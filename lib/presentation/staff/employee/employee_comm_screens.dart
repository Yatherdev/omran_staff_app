import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/staff_type.dart';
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

class _EmployeeChatScreenState extends ConsumerState<EmployeeChatScreen> {
  final _input = TextEditingController();
  bool _internal = false;
  bool _busy = false;

  @override
  void dispose() {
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
    if (body.isEmpty) return;
    setState(() => _busy = true);
    try {
      final conv = await ref.read(requestConversationProvider(widget.orderId).future);
      if (conv == null) return;
      await Supabase.instance.client.rpc('send_chat_message', params: {
        'p_conversation_id': conv['id'],
        'p_body': body,
        'p_internal': _internal,
      });
      _input.clear();
      ref.invalidate(requestConversationProvider(widget.orderId));
    } catch (_) {
      // surfaced by rebuild
    } finally {
      if (mounted) setState(() => _busy = false);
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
                            final mine = m['internal'] == true;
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
                                    if (mine)
                                      const Text('داخلية · مش بتوصل للعميل',
                                          style: TextStyle(
                                              fontFamily:
                                                  'IBMPlexSansArabic',
                                              fontSize: 10,
                                              color: AppColors
                                                  .staffAmberText)),
                                    Text(m['body']?.toString() ?? '',
                                        style: StaffText.cardBody),
                                    Text(
                                      '${(m['created_at']?.toString() ?? '').substring(0, 5)}',
                                      style: StaffText.timelineTime,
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
                        Expanded(
                          child: TextField(
                            controller: _input,
                            style: StaffText.cardBody,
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

class EmployeeConversationsScreen extends ConsumerWidget {
  const EmployeeConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(employeeConversationsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: convs,
      title: 'المحادثات',
      subtitle: 'محادثات الطلبات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(employeeConversationsProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan([
            ('${list.length} محادثات', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش محادثات')
          else
            for (final c in list)
              StaffCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: StaffLtrText(
                    c['order_number']?.toString() ?? '',
                    style: StaffText.tableCode,
                  ),
                  subtitle: Text(
                    (c['last'] as Map?)?['body']?.toString() ?? '—',
                    style: StaffText.cardKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: StaffStatusChip(
                    label: c['status'] == 'open' ? 'مفتوحة' : c['status'].toString(),
                    tone: c['status'] == 'open'
                        ? StaffChipTone.amber
                        : StaffChipTone.neutral,
                  ),
                  onTap: c['request_id'] == null
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => EmployeeChatScreen(
                                orderId: c['request_id'].toString()),
                          )),
                ),
              ),
      ],
    );
  }

  static void _noop() {}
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
          StaffCountRow(span: staffCountSpan([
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
                            style: StaffText.tableCode),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(c['kind']?.toString() ?? '',
                              style: StaffText.tableName,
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
                        style: StaffText.cardBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    if ((c['staff_note'] as String?)?.isNotEmpty ?? false) ...[
                      const SizedBox(height: 6),
                      Text('ردّك: ${c['staff_note']}', style: StaffText.cardKey),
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
    extends ConsumerState<EmployeeNotificationsScreen> {
  bool _marked = false;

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
      children: (list) => [
          StaffCountRow(span: staffCountSpan([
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
                              style: StaffText.cardTitle,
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
                          style: StaffText.cardBody,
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
          StaffCountRow(span: staffCountSpan([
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
                              style: StaffText.cardTitle,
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
                            style: StaffText.timelineTime),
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

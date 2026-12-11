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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
      ],
    );
  }

  static void _noop() {}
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

class EmployeeNotificationsScreen extends ConsumerWidget {
  const EmployeeNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش إشعارات')
          else
            for (final n in list)
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n['type']?.toString() ?? '',
                            style: StaffText.cardTitle,
                          ),
                        ),
                        if (n['read_at'] == null)
                          const StaffStatusChip(
                              label: 'جديدة', tone: StaffChipTone.amber),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n['created_at']?.toString() ?? '',
                      style: StaffText.timelineTime,
                    ),
                  ],
                ),
              ),
      ],
    );
  }

  static void _noop() {}
}

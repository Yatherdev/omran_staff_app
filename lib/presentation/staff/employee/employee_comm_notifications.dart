part of 'employee_comm_screens.dart';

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
        if (n['read_at'] == null) n['id'].toString(),
    ];
    if (unread.isEmpty) return;
    _marked = true;
    try {
      await staffMarkNotificationsRead(unread);
      if (mounted) ref.invalidate(employeeNotificationsProvider);
    } catch (_) {
      _marked = false; // نحاول تاني في المرة الجاية
    }
  }

  Future<void> _open(Map<String, dynamic> n) async {
    final payload = (n['payload'] as Map?) ?? const {};
    final requestId = payload['request_id'] as String?;
    if (requestId == null) return;
    final type = n['type']?.toString();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => type == 'review_reply'
            ? StaffReviewRepliesScreen(orderId: requestId)
            : EmployeeOrderHubScreen(orderId: requestId),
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
        try {
          await ref.read(employeeNotificationsProvider.future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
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
      'quote_declined' => 'العميل رفض العرض',
      'request_cancelled' => 'العميل لغى الطلب',
      'new_photos' => 'صور جديدة من العميل',
      'review_reply' => 'رد العميل على ملاحظتك',
      'review_reply_received' => 'رد العميل على ملاحظتك',
      _ => 'مهمة',
    };

class EmployeeTasksScreen extends ConsumerWidget {
  const EmployeeTasksScreen({super.key});

  Future<void> _close(
      BuildContext context, WidgetRef ref, String taskId) async {
    try {
      await staffCloseTask(taskId);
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
                        Text(
                            'مستحقة: ${formatDateAr(t['due_at']?.toString())}',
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

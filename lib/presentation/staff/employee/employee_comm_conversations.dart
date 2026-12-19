part of 'employee_comm_screens.dart';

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
        try {
          await ref.read(employeeConversationsProvider.future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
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
            StaffProgressive(
              items: shown,
              builder: (item) =>
                  _OrderConversationCard(row: item as Map<String, dynamic>),
            ),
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
            builder: (_) => row['request_id'] == null
                ? EmployeeChatScreen(conversationId: row['id'].toString())
                : EmployeeChatScreen(orderId: row['request_id'].toString()),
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
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../../data/auth_repository.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_realtime.dart';
import '../staff_toast.dart';
import 'employee_comm_screens.dart';
import '../../../core/num_parse.dart';
import '../../../directions/d1_queue/d1_permissions.dart';

/// ردود العميل على المراجعة الفنية.
///
/// الملاحظات بتتقرا من `order_review_notes` (كل ملاحظة مربوطة بأوضة وبصورة
/// ممكن تكون عليها دبوس)، والردود من `order_review_note_replies` — والسياسة
/// بتسمح للفني يقرا الردود المبعوتة على المراجعات اللي هو كاتبها بس.
class StaffReviewNote {
  const StaffReviewNote({
    required this.id,
    required this.position,
    required this.body,
    required this.roomName,
    required this.replyBody,
    required this.repliedAt,
    required this.seen,
  });

  final String id;
  final int position;
  final String body;
  final String roomName;
  final String? replyBody;
  final String? repliedAt;

  /// الفني اطّلع على الرد؟ (`staff_seen_at`).
  final bool seen;

  bool get hasReply => (replyBody ?? '').trim().isNotEmpty;
  bool get isNew => hasReply && !seen;
}

class StaffReviewReplies {
  const StaffReviewReplies({
    required this.notes,
    required this.round,
    required this.reviewedAt,
    required this.isReviewer,
  });

  final List<StaffReviewNote> notes;
  final int round;
  final String? reviewedAt;

  /// اللي فاتح الشاشة هو اللي كتب المراجعة؟ الردود متاحة له بس، فأي شاشة
  /// لغيره متقولش «مفيش رد» وهي مش شايفة الردود.
  final bool isReviewer;

  int get withReply => notes.where((n) => n.hasReply).length;
  int get newReplies => notes.where((n) => n.isNew).length;
  int get withoutReply => notes.length - withReply;

  /// الملاحظات مجمّعة بالأوضة، بترتيب أول ظهور.
  Map<String, List<StaffReviewNote>> get byRoom {
    final out = <String, List<StaffReviewNote>>{};
    for (final n in notes) {
      out.putIfAbsent(n.roomName, () => []).add(n);
    }
    return out;
  }
}

final staffReviewRepliesProvider =
    FutureProvider.family<StaffReviewReplies, String>((ref, orderId) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final client = Supabase.instance.client;
  const wait = Duration(seconds: 20);

  final reviews = await client
      .from('order_reviews')
      .select('id, round, reviewed_at, reviewer_id')
      .eq('request_id', orderId)
      .order('round', ascending: false)
      .limit(1)
      .timeout(wait);
  if ((reviews as List).isEmpty) {
    return const StaffReviewReplies(
        notes: [], round: 0, reviewedAt: null, isReviewer: false);
  }
  final review = reviews.first as Map;
  final round = intOrNull(review['round']) ?? 1;
  final reviewedAt = review['reviewed_at']?.toString();
  final reviewId = review['id'] as String;
  final reviewerId = review['reviewer_id']?.toString();
  final me = Supabase.instance.client.auth.currentUser?.id;
  final isReviewer = reviewerId != null && me != null && reviewerId == me;

  final notes = await client
      .from('order_review_notes')
      .select('id, position, body_ar, room_id')
      .eq('review_id', reviewId)
      .order('position')
      .timeout(wait);
  if ((notes as List).isEmpty) {
    return StaffReviewReplies(
        notes: const [],
        round: round,
        reviewedAt: reviewedAt,
        isReviewer: isReviewer);
  }

  final noteIds = [for (final n in notes) (n as Map)['id'] as String];
  final roomIds = [
    for (final n in notes)
      if ((n as Map)['room_id'] != null) n['room_id'] as String,
  ];

  // لو مش صاحب المراجعة، السياسة مش هترجع ردود — مش هنعتبر ده «مفيش رد».
  final replies = isReviewer
      ? await client
          .from('order_review_note_replies')
          .select('note_id, body_ar, state, sent_at, staff_seen_at')
          .inFilter('note_id', noteIds)
          .timeout(wait)
      : const <dynamic>[];

  // اسم الأوضة من تصنيفها؛ أعمدة request_rooms المسموحة للستاف بتكفي.
  final roomName = <String, String>{};
  if (roomIds.isNotEmpty) {
    final rooms = await client
        .from('request_rooms')
        .select('id, category_id, categories(name_ar)')
        .inFilter('id', roomIds)
        .timeout(wait);
    for (final r in rooms as List) {
      final m = r as Map;
      final cat = m['categories'];
      final name = cat is Map ? (cat['name_ar']?.toString() ?? '') : '';
      if (name.isNotEmpty) roomName[m['id'] as String] = name;
    }
  }

  final replyByNote = <String, Map>{
    for (final r in replies)
      if ((r as Map)['state'] == 'sent') r['note_id'] as String: r,
  };

  return StaffReviewReplies(
    round: round,
    reviewedAt: reviewedAt,
    isReviewer: isReviewer,
    notes: [
      for (final n in notes)
        () {
          final m = n as Map;
          final reply = replyByNote[m['id']];
          return StaffReviewNote(
            id: m['id'] as String,
            position: intOrNull(m['position']) ?? 0,
            body: m['body_ar']?.toString() ?? '',
            roomName: roomName[m['room_id']] ?? 'المراجعة',
            replyBody: reply?['body_ar']?.toString(),
            repliedAt: reply?['sent_at']?.toString(),
            seen: reply?['staff_seen_at'] != null,
          );
        }(),
    ],
  );
});

class StaffReviewRepliesScreen extends ConsumerWidget {
  const StaffReviewRepliesScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(staffReviewRepliesProvider(orderId));
    return StaffAsyncScaffold<StaffReviewReplies>(
      value: d,
      title: 'ردود العميل على المراجعة',
      subtitle: 'المراجعة الفنية',
      loadingRows: 4,
      onClose: staffClose(context),
      onRetry: () => ref.invalidate(staffReviewRepliesProvider(orderId)),
      subtitleOf: (m) => m.notes.isEmpty
          ? 'مفيش مراجعة'
          : 'جولة ${formatNumberAr(m.round)} · ${formatNumberAr(m.notes.length)} ملاحظة',
      children: (m) {
        if (m.notes.isEmpty) {
          return const [
            StaffEmptyState(
              title: 'مفيش مراجعة فنية على الطلب ده',
              message: 'لما تتكتب مراجعة، ملاحظاتها وردود العميل عليها هتظهر هنا.',
            ),
          ];
        }
        final rooms = m.byRoom;
        return [
          if (!m.isReviewer) ...[
            const StaffNote(
              text: 'الردود دي متاحة للفني اللي كتب المراجعة بس. '
                  'لو محتاج تشوف رد العميل، كلّم الفني صاحب المراجعة.',
              kind: StaffNoteKind.amber,
            ),
            const SizedBox(height: 12),
          ],
          if (m.isReviewer)
            StaffKpiStrip(items: [
            StaffKpi(
                label: 'ملاحظات',
                value: formatNumberAr(m.notes.length)),
            StaffKpi(
                label: 'عليها رد',
                value: formatNumberAr(m.withReply),
                detailTone:
                    m.withReply > 0 ? StaffKpiTone.up : StaffKpiTone.neutral),
            StaffKpi(
                label: 'ردود جديدة',
                value: formatNumberAr(m.newReplies),
                detailTone:
                    m.newReplies > 0 ? StaffKpiTone.up : StaffKpiTone.neutral),
            StaffKpi(
                label: 'من غير رد',
                value: formatNumberAr(m.withoutReply),
                detailTone:
                    m.withoutReply > 0 ? StaffKpiTone.down : StaffKpiTone.neutral),
          ]),
          const SizedBox(height: 12),
          for (final entry in rooms.entries) ...[
            StaffSectionHeader(
                title: '${entry.key} · ${formatNumberAr(entry.value.length)}'),
            for (final n in entry.value)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StaffCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(n.body,
                                style: StaffText.of(context).cardBody),
                          ),
                          StaffStatusChip(
                            label: !m.isReviewer
                                ? 'متاح للفني'
                                : n.isNew
                                    ? 'جديد'
                                    : (n.hasReply ? 'عليه رد' : 'مفيش رد'),
                            tone: !m.isReviewer
                                ? StaffChipTone.neutral
                                : n.isNew
                                    ? StaffChipTone.accent
                                    : (n.hasReply
                                        ? StaffChipTone.green
                                        : StaffChipTone.amber),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (n.hasReply) ...[
                        Text('رد العميل',
                            style: StaffText.of(context).cardKey),
                        const SizedBox(height: 2),
                        Text(n.replyBody!,
                            style: StaffText.of(context).cardBody),
                        const SizedBox(height: 2),
                        Text(
                          formatDateArOr(n.repliedAt) == '—'
                              ? '—'
                              : '${formatDateArOr(n.repliedAt)} · ${formatTimeAr(n.repliedAt)}',
                          style: StaffText.of(context).timelineTime,
                        ),
                        if (n.isNew) ...[
                          const SizedBox(height: 6),
                          StaffButton(
                            label: 'علّم إنه اطّلع',
                            kind: StaffButtonKind.secondary,
                            onPressed: canAckReviewReply(ref)
                                ? () => _ack(context, ref, n.id)
                                : null,
                          ),
                        ],
                      ] else
                        Text(
                            m.isReviewer
                                ? 'العميل ماردش على الملاحظة دي لحد دلوقتي.'
                                : 'الردود بتظهر للفني اللي كتب المراجعة.',
                            style: StaffText.of(context).cardKey),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          StaffButton(
            label: 'رد على العميل',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => EmployeeChatScreen(orderId: orderId),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const StaffNote(
            text:
                'الردود المبعوتة بس هي اللي بتظهر هنا، وعلى المراجعات اللي انت كاتبها.',
          ),
        ];
      },
    );
  }

  /// الفني بيعلّم إنه اطّلع على الرد، فالعلامة تختفي.
  Future<void> _ack(BuildContext context, WidgetRef ref, String noteId) async {
    try {
      await Supabase.instance.client
          .rpc<void>('staff_ack_review_reply', params: {'p_note_id': noteId})
          .timeout(const Duration(seconds: 10));
      ref.invalidate(staffReviewRepliesProvider(orderId));
    } catch (e) {
      if (context.mounted) {
        staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
      }
    }
  }
}

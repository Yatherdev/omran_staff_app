// اتجاه ١ — ردود العميل على المراجعة: اللي مستني رد مني.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_review_replies_screen.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'employee_chat_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ReviewRepliesScreen extends ConsumerWidget {
  const D1ReviewRepliesScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final replies = ref.watch(staffReviewRepliesProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'ردود العميل'),
      body: replies.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(staffReviewRepliesProvider(orderId)),
        ),
        data: (r) {
          if (r.notes.isEmpty) {
            return const D1Empty(
              title: 'مفيش ردود',
              message: 'العميل ماردش على المراجعة لسه.',
            );
          }
          final waiting = r.notes.where((n) => (n.replyBody ?? '').isNotEmpty && !n.seen).length;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Stat(
                      label: 'ردود مستنية مني',
                      value: formatNumberAr(waiting),
                      tone: waiting > 0 ? D1StatTone.bad : D1StatTone.good,
                    ),
                    const SizedBox(height: D1.gap),
                    for (final n in r.notes) ...[
                      D1Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.body, style: StaffText.of(context).cardBody),
                            if ((n.replyBody ?? '').isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text('رد العميل: ${n.replyBody}',
                                  style: StaffText.of(context)
                                      .s(12, FontWeight.w400, AppColors.staffQuietText)),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'رد',
                action: waiting > 0 ? 'رد على ${formatNumberAr(waiting)} ملاحظة' : 'مفيش حاجة مستنية',
                reason: waiting > 0 ? 'العميل مستني ردك' : 'كل الردود اتقرت',
                // الرد على العميل بيتم في المحادثة — نفس مسار الشاشة القديمة.
                onPressed: waiting > 0
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => D1ChatScreen(orderId: orderId),
                          ),
                        )
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

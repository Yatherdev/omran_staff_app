// اتجاه ١ — المراجعة اتبعتت للعميل: إيه اللي شافه، وإيه اللي طلبه، والخطوة الجاية.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_quote_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../core/num_parse.dart';

class D1ReviewSentScreen extends ConsumerWidget {
  const D1ReviewSentScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeReviewProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = detail?.order;
    return D1Scaffold(
      appBar: StaffAppBar(
        title: 'المراجعة اتبعتت',
        subtitle: o == null ? 'مستني رد العميل' : '${o.orderNumber} · ${o.customerName}',
      ),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeReviewProvider(orderId)),
        ),
        data: (m) {
          final review = m['review'] as Map?;
          final notes = [
            for (final n in (m['notes'] as List? ?? const []))
              if (n is Map) n,
          ];
          final changes = [
            for (final c in (m['changes'] as List? ?? const []))
              if (c is Map) c,
          ];
          if (review == null) {
            return const D1Empty(
              title: 'مفيش مراجعة متسجلة',
              message: 'المراجعة بتتسجل لما تتبعت للعميل من شاشة العرض.',
            );
          }
          final round = review['round'];
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(
                        label: 'الجولة',
                        value: round == null
                            ? '—'
                            : 'مراجعة ${formatCountAr(numOr(round))}',
                        strong: true),
                    D1Row(
                        label: 'اتبعتت في',
                        value: formatDateArOr(review['reviewed_at']?.toString())),
                    D1Row(
                        label: 'ملاحظات العميل',
                        value: formatCountAr(notes.length)),
                    D1Row(
                        label: 'تعديلات مطلوبة',
                        value: formatCountAr(changes.length)),
                  ],
                ),
              ),
              if (changes.isNotEmpty) ...[
                const SizedBox(height: D1.gap),
                const D1SectionTitle(
                    title: 'التعديلات', hint: 'اللي العميل طلبه'),
                D1Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < changes.length; i++) ...[
                        if (i > 0) const Divider(height: 16),
                        _ChangeRow(change: changes[i]),
                      ],
                    ],
                  ),
                ),
              ],
              if (notes.isNotEmpty) ...[
                const SizedBox(height: D1.gap),
                const D1SectionTitle(
                    title: 'الملاحظات', hint: 'اللي العميل شافها'),
                D1Card(
                  child: Column(
                    children: [
                      for (final n in notes)
                        D1Row(
                          label: n['position'] == null
                              ? 'ملاحظة'
                              : 'ملاحظة ${formatCountAr(numOr(n['position']))}',
                          value: (n['body_ar'] ?? '—').toString(),
                          dense: true,
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: D1.gap),
              D1RunButton(
                label: 'كمّل لعرض السعر',
                run: () async {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => D1QuoteScreen(orderId: orderId),
                  ));
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.change});

  final Map change;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final saving = numOrNull(change['saving_egp']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${change['from_ar'] ?? '—'} ← ${change['to_ar'] ?? '—'}',
                style: t.cardValue,
              ),
            ),
            const SizedBox(width: 8),
            Text(_stateAr(change['state']?.toString()),
                style: t.s(11.5, FontWeight.w700, _stateColor(change['state']))),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          [
            if (saving != null && saving != 0) 'الوفر ${formatEgpAr(saving)}',
            if (change['decided_at'] != null)
              'اتقرر ${formatDateArOr(change['decided_at']?.toString())}',
            if ((change['decided_note'] ?? '').toString().isNotEmpty)
              '«${change['decided_note']}»',
          ].join(' · '),
          style: t.s(11, FontWeight.w400, AppColors.staffLabel),
        ),
      ],
    );
  }

  static String _stateAr(String? s) => switch (s) {
        'accepted' => 'اتقبل',
        'declined' => 'اترفض',
        'pending' => 'مستني',
        _ => '—',
      };

  static Color _stateColor(dynamic s) => switch (s) {
        'accepted' => AppColors.staffOkText,
        'declined' => AppColors.staffBadText,
        _ => AppColors.staffLabel,
      };
}

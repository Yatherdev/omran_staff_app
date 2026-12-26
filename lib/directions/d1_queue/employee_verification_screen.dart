// اتجاه ١ — التحقق المالي: عروض الأسعار اللي محتاجة مراجعة قبل ما تتبعت.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_quote_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../../core/app_clock.dart';

class D1VerificationScreen extends ConsumerWidget {
  const D1VerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(verificationsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'التحقق المالي', subtitle: 'عروض مستنية مراجعة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(verificationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة مستنية',
              message: 'مفيش عروض محتاجة مراجعة دلوقتي.',
            );
          }
          final open = items.where((i) => i.status != 'approved' && i.status != 'rejected');
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'طلبات تحقق', value: formatNumberAr(items.length)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'مستنية قرار', value: formatNumberAr(open.length)),
                          const SizedBox(width: 18),
                          D1Stat(
                            label: 'قيمة العروض',
                            value: formatEgpAr(items.fold<double>(0, (s, i) => s + i.total)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    for (final i in items) ...[
                      D1RowCard(
                        title: i.orderNumber.isEmpty ? 'طلب' : i.orderNumber,
                        subtitle: [
                          if (i.requestedBy.isNotEmpty) 'طلبها ${i.requestedBy}',
                          'نسخة ${formatNumberAr(i.versionNo)}',
                          _ageAr(i.createdAt),
                        ].join(' · '),
                        status: d1StatusAr(i.status),
                        amount: i.total > 0 ? formatEgpAr(i.total) : '—',
                        // التحقق بيفتح عرض السعر اللي مستني القرار.
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => D1QuoteScreen(orderId: i.requestId),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'راجع',
                action: open.isEmpty ? 'كله اتراجع' : 'راجع أقدم طلب',
                reason: open.isEmpty
                    ? 'مفيش حاجة مستنية قرار'
                    : '${formatNumberAr(open.length)} عرض مستني قرار',
                onPressed: open.isEmpty
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                D1QuoteScreen(orderId: open.first.requestId),
                          ),
                        ),
              ),
            ],
          );
        },
      ),
    );
  }

  static String _ageAr(DateTime? d) {
    if (d == null) return 'من غير تاريخ';
    final days = appNow().difference(d).inDays;
    if (days <= 0) return 'النهاردة';
    return 'من ${formatNumberAr(days)} يوم';
  }
}

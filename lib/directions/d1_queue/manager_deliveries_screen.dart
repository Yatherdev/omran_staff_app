// اتجاه ١ — التسليمات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_delivery_review_screen.dart';

class D1ManagerDeliveriesScreen extends ConsumerWidget {
  const D1ManagerDeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerDeliveriesProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'التسليمات', subtitle: 'اللي اتسلّم واللي مستني'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerDeliveriesProvider),
        ),
        data: (raw) {
          final list = _asList(raw);
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'التسليم برصيد ناقص محتاج مراجعتك.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'تسليمات', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'إجمالي الرصيد',
                      value: formatEgpAr(_sumBalance(list)),
                      tone: D1StatTone.bad,
                    ),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'أقدم تسليم',
                      value: '${formatNumberAr(_oldestDays(list))} يوم',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['order_number'] ?? '—'}',
                  subtitle: [
                    '${row['customer_name'] ?? ''}',
                    'اتسلّم ${formatDateArOr('${row['delivered_at'] ?? ''}')}',
                    _ageAr('${row['delivered_at'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  // deliveries مالهاش عمود state/status. الحالة بتتشتق من
                  // decision + review_requested_at — قبل كده كانت المقارنة
                  // بـ'pending_review' فكانت العلامة مستحيل تظهر.
                  status: _deliveryStateAr(row),
                  amount: formatEgpAr(((row['outstanding_amount_egp'] as num?) ?? 0).toDouble()),
                  flag: _waitingReview(row) ? 'مستني مراجعة' : '',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1ManagerDeliveryReviewScreen(
                          orderId: '${row['request_id'] ?? ''}'),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  /// بعض الـproviders بترجّع List وبعضها Map — بنتعامل مع الاتنين.
  static List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      for (final v in raw.values) {
        if (v is List) {
          return [
            for (final r in v)
              if (r is Map) r.cast<String, dynamic>(),
          ];
        }
      }
    }
    return const [];
  }

  static double _sumBalance(List<Map<String, dynamic>> rows) {
    var total = 0.0;
    for (final r in rows) {
      total += ((r['outstanding_amount_egp'] as num?) ?? 0).toDouble();
    }
    return total;
  }

  static int _oldestDays(List<Map<String, dynamic>> rows) {
    var most = 0;
    for (final r in rows) {
      final d = DateTime.tryParse('${r['delivered_at'] ?? ''}');
      if (d == null) continue;
      final days = DateTime.now().difference(d).inDays;
      if (days > most) most = days;
    }
    return most;
  }

  static String _ageAr(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return '';
    final days = DateTime.now().difference(d).inDays;
    return days <= 0 ? 'النهاردة' : 'بقاله ${formatNumberAr(days)} يوم';
  }

  static String _money(Map<String, dynamic> row) {
    final pay = row['payment'];
    final v = row['total'] ??
        row['total_egp'] ??
        row['amount_egp'] ??
        row['amount'] ??
        row['paid_egp'] ??
        row['price'] ??
        (pay is Map ? pay['amount_egp'] : null);
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

/// مستني مراجعة: اتطلب مراجعة ومفيش قرار لسه.
bool _waitingReview(Map<String, dynamic> row) =>
    row['review_requested_at'] != null && row['decision'] == null;

String _deliveryStateAr(Map<String, dynamic> row) {
  final d = row['decision']?.toString();
  if (d == 'approved') return 'اتقبل';
  if (d == 'refused') return 'اترفض';
  if (_waitingReview(row)) return 'مستني المراجعة';
  return 'اتسلّم';
}

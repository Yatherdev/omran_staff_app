// اتجاه ١ — المراجعة.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerReviewScreen extends ConsumerWidget {
  const D1ManagerReviewScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerQuotesProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'المراجعة', subtitle: 'اللي العميل ردّ عليه'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerQuotesProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش بيانات',
              message: 'لسه مفيش حاجة هنا.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              for (final r in rows.take(30)) ...[
                D1RowCard(
                  title: '${r['order_number'] ?? '—'}',
                  subtitle: [
                    '${r['customer_name'] ?? ''}',
                    _marginAr(r),
                    _stateAr('${r['status'] ?? r['state'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${r['status'] ?? r['state'] ?? ''}'),
                  amount: _money(r),
                  onTap: () => staffToast(context, 'بتفتح عرض ${r['order_number'] ?? ''}',
                      kind: StaffToastKind.info),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  static List<Map<String, dynamic>> _rows(dynamic raw) {
    if (raw is List) {
      return [
        for (final r in raw)
          if (r is Map) r.cast<String, dynamic>(),
      ];
    }
    if (raw is Map) {
      return [raw.cast<String, dynamic>()];
    }
    return const [];
  }

  /// هامش العرض — المدير بيراجع الربح قبل ما يبعت.
  static String _marginAr(Map<String, dynamic> r) {
    final m = (r['margin_egp'] as num?)?.toDouble();
    final p = (r['margin_percent'] as num?)?.toDouble();
    if (m == null && p == null) return '';
    if (m != null && p != null) {
      return 'هامش ${formatEgpAr(m)} (${formatPercentAr(p)})';
    }
    return m != null ? 'هامش ${formatEgpAr(m)}' : 'هامش ${formatPercentAr(p)}';
  }

  /// «مستني قرارك» / «اتبعت للعميل» — بيفرق في اللي بتراجعه.
  static String _stateAr(String state) => switch (state) {
        'draft' => 'مسودة عند الموظف',
        'sent' => 'اتبعت للعميل',
        'accepted' => 'العميل وافق',
        'rejected' => 'العميل رفض',
        _ => '',
      };

  static String _money(Map<String, dynamic> row) {
    final v = row['total'] ?? row['total_egp'] ?? row['amount_egp'] ?? row['margin_egp'] ?? row['revenue'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

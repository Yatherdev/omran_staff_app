// اتجاه ١ — اتسلّم.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'manager_order_detail_screen.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerDeliveredScreen extends ConsumerStatefulWidget {
  const D1ManagerDeliveredScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  ConsumerState<D1ManagerDeliveredScreen> createState() =>
      _D1ManagerDeliveredScreenState();
}

class _D1ManagerDeliveredScreenState
    extends ConsumerState<D1ManagerDeliveredScreen> {
  /// ٠ = اتسلّم · ١ = مقفولة.
  int _chip = 0;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(managerDeliveriesProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'اتسلّم', subtitle: 'الطلبات المسلّمة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerDeliveriesProvider),
        ),
        data: (raw) {
          final all = _rows(raw);
          final rows = [
            for (final r in all)
              if (_chip == 1
                  ? r['request_status'] == 'closed'
                  : r['request_status'] != 'closed')
                r,
          ];
          if (all.isEmpty) {
            return const D1Empty(
              title: 'مفيش تسليمات',
              message: 'أول ما تسلّم طلب هيظهر هنا.',
            );
          }
          final outstanding = rows.fold<double>(
            0,
            (sum, r) => sum + ((r['outstanding_amount_egp'] as num?)?.toDouble() ?? 0),
          );
          final waiting = rows
              .where((r) =>
                  r['review_requested_at'] != null && r['decision'] == null)
              .length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  Expanded(
                      child: D1Stat(
                          label: 'تسليمات', value: formatNumberAr(rows.length))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: D1Stat(
                          label: 'مستنية مراجعة',
                          value: formatNumberAr(waiting),
                          tone: waiting > 0 ? D1StatTone.bad : D1StatTone.good)),
                ],
              ),
              const SizedBox(height: 10),
              D1Stat(label: 'رصيد ناقص على التسليمات', value: formatEgpAr(outstanding)),
              const SizedBox(height: D1.gap),
              // تابين: اللي اتسلّم ولسه شغال، واللي اتقفل وخرج من الشغل.
              StaffFilterChips(
                options: const ['اتسلّم', 'مقفولة'],
                selectedIndex: _chip,
                onSelect: (i) => setState(() => _chip = i),
              ),
              const SizedBox(height: D1.gap),
              for (final r in rows) ...[
                D1RowCard(
                  title: (r['order_number'] ?? '—').toString(),
                  subtitle: [
                    (r['customer_name'] ?? '').toString(),
                    if (r['delivered_at'] != null)
                      'اتسلّم ${formatDateAr('${r['delivered_at']}')}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: _stateAr(r),
                  amount: (r['outstanding_amount_egp'] as num?) != null
                      ? formatEgpAr((r['outstanding_amount_egp'] as num).toDouble())
                      : '—',
                  onTap: () {
                    final orderId = (r['request_id'] ?? '').toString();
                    if (orderId.isEmpty) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => D1ManagerOrderDetailScreen(orderId: orderId),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }

  /// حالة التسليم: مراجعة رصيد ناقص → قرار → خلص.
  static String _stateAr(Map<String, dynamic> r) {
    final decision = '${r['decision'] ?? ''}';
    if (decision == 'approved') return 'الرصيد الناقص اتقبل';
    if (decision == 'refused') return 'الرصيد الناقص اترفض';
    if (r['review_requested_at'] != null) return 'مستني مراجعة المدير';
    return 'متسلّم';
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

  static String _money(Map<String, dynamic> row) {
    final v = row['total'] ?? row['total_egp'] ?? row['amount_egp'] ?? row['margin_egp'] ?? row['revenue'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

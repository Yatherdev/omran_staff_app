// اتجاه ١ — الحجوزات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerBookingsScreen extends ConsumerWidget {
  const D1ManagerBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerBookingsProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الحجوزات', subtitle: 'المعاينات والتركيب'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerBookingsProvider),
        ),
        data: (raw) {
          final list = _asList(raw);
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'الحجز المتعارض بيوقف الفني.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'مواعيد', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'مستني تأكيد',
                      value: formatNumberAr(
                        list.where((r) => '${r['status'] ?? ''}' == 'pending').length,
                      ),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['customer_name'] ?? row['order_number'] ?? '—'}',
                  subtitle: [
                    d1BookingKindAr('${row['kind'] ?? ''}'),
                    formatDateAr('${row['scheduled_at'] ?? ''}'),
                    formatTimeAr('${row['scheduled_at'] ?? ''}'),
                    if ('${row['address'] ?? ''}'.isNotEmpty) '${row['address']}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${row['status'] ?? ''}'),
                  amount: '',
                  flag: '${row['status'] ?? ''}' == 'pending' ? 'مستني تأكيد' : '',
                  onTap: () => staffToast(context, 'بتفتح حجز ${row['customer_name'] ?? ''}',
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

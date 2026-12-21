// اتجاه ١ — المحادثات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerConversationsScreen extends ConsumerWidget {
  const D1ManagerConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerConversationsProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'المحادثات', subtitle: 'كل محادثة عميل'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerConversationsProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'لسه مفيش بيانات.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'محادثات', value: formatNumberAr(rows.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'فيها رسايل جديدة',
                      value: formatNumberAr(
                        rows.where((r) => ((r['unread'] as num?) ?? 0) > 0).length,
                      ),
                      tone: D1StatTone.bad,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final r in rows.take(40)) ...[
                D1RowCard(
                  title: '${r['customer_name'] ?? r['full_name'] ?? '—'}',
                  subtitle: [
                    if ('${r['last_message'] ?? r['body'] ?? ''}'.isNotEmpty)
                      '${r['last_message'] ?? r['body']}',
                    if ('${r['order_number'] ?? ''}'.isNotEmpty) '${r['order_number']}',
                    formatTimeAr('${r['last_message_at'] ?? ''}'),
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: ((r['unread'] as num?) ?? 0) > 0
                      ? '${formatNumberAr((r['unread'] as num).toInt())} جديد'
                      : 'مقروء',
                  amount: '',
                  onTap: () => staffToast(context, 'بتفتح محادثة ${r['customer_name'] ?? ''}',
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

  static String _money(Map<String, dynamic> row) {
    final v = row['amount_egp'] ?? row['total'] ?? row['total_egp'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '';
  }
}

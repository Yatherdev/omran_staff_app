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
import 'employee_chat_screen.dart';

class D1ManagerConversationsScreen extends ConsumerWidget {
  const D1ManagerConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerConversationsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المحادثات', subtitle: 'كل محادثة عميل'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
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
                      label: 'مفتوحة',
                      value: formatNumberAr(
                        rows.where((r) => '${r['status'] ?? ''}' == 'open').length,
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
                  // الأعمدة الحقيقية: conversations(id, request_id, customer_id,
                  // status, updated_at) + order_number + customer_name.
                  subtitle: [
                    if ('${r['order_number'] ?? ''}'.isNotEmpty) 'طلب ${r['order_number']}',
                    if ('${r['updated_at'] ?? ''}'.isNotEmpty)
                      'آخر حركة ${formatDateAr('${r['updated_at']}')}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${r['status'] ?? ''}'),
                  amount: '',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          D1ChatScreen(conversationId: '${r['id'] ?? ''}'),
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

}

// اتجاه ١ — المحادثات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ConversationsScreen extends ConsumerWidget {
  const D1ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeConversationsProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'المحادثات', subtitle: 'كل عميل بيكلمك'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeConversationsProvider),
        ),
        data: (raw) {
          final rows = _rows(raw);
          if (rows.isEmpty) {
            return const D1Empty(title: 'مفيش حاجة هنا', message: 'أول ما يوصل شغل هيظهر هنا.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'العدد', value: formatNumberAr(rows.length)),
              const SizedBox(height: D1.gap),
              for (final r in rows.take(40)) ...[
                D1RowCard(
                  title: (r['customer_name'] ?? r['full_name'] ?? r['order_number'] ?? '—').toString(),
                  subtitle: [
                    if ('${r['last_message'] ?? ''}'.isNotEmpty) '${r['last_message']}',
                    if ('${r['order_number'] ?? ''}'.isNotEmpty) '${r['order_number']}',
                  ].join(' · '),
                  status: _unreadAr(r),
                  amount: '',
                  onTap: () => staffToast(context, 'بتفتح محادثة ${r['customer_name'] ?? ''}', kind: StaffToastKind.info),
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

  /// الحالة هنا معناها «فيه رسايل مش مقروءة» — مش حالة طلب.
  static String _unreadAr(Map<String, dynamic> row) {
    final n = (row['unread'] as num?)?.toInt() ?? 0;
    return n > 0 ? '${formatNumberAr(n)} جديد' : 'مقروء';
  }
}

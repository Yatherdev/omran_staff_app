// اتجاه ١ — المحادثات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'employee_chat_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ConversationsScreen extends ConsumerWidget {
  const D1ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeConversationsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المحادثات', subtitle: 'كل عميل بيكلمك'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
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
              D1Stat(label: 'العدد', value: formatBigCountAr(rows.length)),
              const SizedBox(height: D1.gap),
              for (final r in rows.take(40)) ...[
                D1RowCard(
                  title: (r['customer_name'] ?? r['full_name'] ?? r['order_number'] ?? '—').toString(),
                  // الأعمدة الحقيقية: conversations(id, request_id, status,
                  // updated_at) + order_number من الطلب.
                  subtitle: [
                    if ('${r['order_number'] ?? ''}'.isNotEmpty) 'طلب ${r['order_number']}',
                    if ('${r['updated_at'] ?? ''}'.isNotEmpty)
                      'آخر حركة ${formatDateAr('${r['updated_at']}')}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: d1StatusAr('${r['status'] ?? ''}'),
                  amount: '',
                  // الصف بيفتح المحادثة نفسها: محادثة الطلب بالطلب،
                  // والمحادثة العامة «كلمنا من غير طلب» بالمعرف — قبل كده
                  // الصفوف العامة كانت بتتضغط من غير أي حاجة تحصل، فرسايل
                  // العميل العامة كانت بتضيع من غير رد.
                  onTap: () {
                    final requestId = '${r['request_id'] ?? ''}';
                    final convId = '${r['id'] ?? ''}';
                    if (requestId.isEmpty && convId.isEmpty) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => requestId.isNotEmpty
                            ? D1ChatScreen(orderId: requestId)
                            : D1ChatScreen(conversationId: convId),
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
}

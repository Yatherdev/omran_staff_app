// اتجاه ١ — الإشعارات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1NotificationsScreen extends ConsumerWidget {
  const D1NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(employeeNotificationsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الإشعارات', subtitle: 'كل حاجة حصلت على شغلك'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeNotificationsProvider),
        ),
        data: (raw) {
          final rows = [
            for (final r in (raw is List ? raw : const []))
              if (r is Map) r.cast<String, dynamic>(),
          ];
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش جديد',
              message: 'أي تحديث على شغلك هيظهر هنا.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              for (final r in rows.take(30)) ...[
                D1RowCard(
                  // الإشعارات جدولها (type, payload, read_at) — العنوان والنص
                  // جوّه payload، مش أعمدة.
                  title: _notifTitle(r),
                  subtitle: _notifSubtitle(r),
                  // الإشعار بيروح للطلب بتاعه؛ لو مفيش طلب، الصف معلومة بس.
                  onTap: () {
                    final orderId =
                        (_payload(r)['request_id'] ?? r['request_id'] ?? '')
                            .toString();
                    if (orderId.isEmpty) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => D1OrderScreen(orderId: orderId),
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
}

String _notifTitle(Map<String, dynamic> r) {
  final t = _payload(r)['title_ar'];
  if (t != null && '$t'.trim().isNotEmpty) return '$t';
  return d1StatusAr('${r['type'] ?? ''}');
}

String _notifSubtitle(Map<String, dynamic> r) {
  final body = _payload(r)['body_ar'];
  final date = formatDateAr('${r['created_at'] ?? ''}');
  return [
    if (body != null && '$body'.trim().isNotEmpty) '$body',
    if (date.isNotEmpty) date,
  ].join(' · ');
}

/// حمولة الإشعار: عنوانه ونصه بيتخزنوا جوّه payload.
Map<String, dynamic> _payload(Map<String, dynamic> row) {
  final raw = row['payload'];
  return raw is Map ? raw.cast<String, dynamic>() : const <String, dynamic>{};
}

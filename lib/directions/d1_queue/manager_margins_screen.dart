// اتجاه ١ — الهوامش.
//
// managerQuoteMarginsProvider بترجّع Map<quote_id, نسبة الهامش>، مش صفوف.
// الشاشة القديمة كانت بتتعامل معاها كأنها صفوف، فكانت بتطلع فاضية دايماً.
// هنا: أرقام الطلبات والعملاء والإجمالي من managerQuotesProvider (أعمدة حقيقية)،
// والنسبة تتوصل بالـid من خريطة الهوامش.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_margin_detail_screen.dart';

class D1ManagerMarginsScreen extends ConsumerWidget {
  const D1ManagerMarginsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(managerQuotesProvider);
    final margins = ref.watch(managerQuoteMarginsProvider);
    // نسبة الهامش بتيجي من RPC للمدير بس — لو مش متاحة تفضل «مش معروف».
    final marginOf = margins.valueOrNull ?? const <String, double?>{};

    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الهوامش', subtitle: 'هامش كل عرض سعر'),
      body: quotes.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerQuotesProvider),
        ),
        data: (rows) {
          final list = [
            for (final q in rows)
              if (q['current_version_id'] != null) q,
          ];
          if (list.isEmpty) {
            return const D1Empty(title: 'مفيش عروض هنا', message: 'الهامش بيظهر على العروض اللي ليها نسخة.');
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'عدد العروض', value: formatNumberAr(list.length)),
              const SizedBox(height: D1.gap),
              for (final q in list.take(30)) ...[
                D1RowCard(
                  title: (q['order_number'] ?? '—').toString(),
                  subtitle: (q['customer_name'] ?? '').toString(),
                  status: switch (marginOf[q['id']]) {
                    null => 'الهامش مش معروف',
                    final double p => 'هامش ${formatNumberAr(p.round())}٪',
                  },
                  amount: _total(q['version']),
                  // ضغطة الصف بتفتح هوامش البنود لنفس النسخة — مفيش توست.
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1ManagerMarginDetailScreen(
                        orderId: (q['request_id'] ?? q['id'] ?? '').toString(),
                        versionId: (q['current_version_id'] ?? '').toString(),
                      ),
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

  /// إجمالي النسخة الحالية: quote_versions.total.
  static String _total(dynamic version) {
    if (version is! Map) return '—';
    final v = version['total'];
    if (v is num && v > 0) return formatEgpAr(v);
    return '—';
  }
}

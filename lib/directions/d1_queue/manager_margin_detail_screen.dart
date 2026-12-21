// اتجاه ١ — هوامش البنود: هامش كل بند في نسخة عرض واحدة.
//
// المصدر `staff_quote_margins` (بترجّع `items[]` بهوامش البنود و`totals`).
// الشاشة القديمة كانت بتقرا `managerQuoteMarginsProvider` — وهي خريطة
// quote_id → نسبة — كأنها صفوف، فكانت بتطلع صف واحد عنوانه «—».

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerMarginDetailScreen extends ConsumerWidget {
  const D1ManagerMarginDetailScreen({super.key, this.orderId = 'r-1', this.versionId = ''});

  final String orderId;

  /// نسخة العرض المطلوبة. فاضية = أحدث عرض ليه نسخة.
  final String versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(managerQuotesProvider);

    return quotes.when(
      loading: () => const D1Scaffold(
        appBar: StaffAppBar(title: 'هوامش البنود', subtitle: 'هامش كل بند'),
        body: D1Loading(),
      ),
      error: (e, _) => D1Scaffold(
        appBar: const StaffAppBar(title: 'هوامش البنود', subtitle: 'هامش كل بند'),
        body: D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerQuotesProvider),
        ),
      ),
      data: (list) {
        final version = versionId.isNotEmpty ? versionId : _newestVersion(list);
        if (version.isEmpty) {
          return const D1Scaffold(
            appBar: StaffAppBar(title: 'هوامش البنود', subtitle: 'هامش كل بند'),
            body: D1Empty(title: 'مفيش عرض', message: 'الهامش بيظهر على العروض اللي ليها نسخة.'),
          );
        }
        final margins = ref.watch(quoteMarginsProvider(version));
        return D1Scaffold(
          appBar: const StaffAppBar(title: 'هوامش البنود', subtitle: 'هامش كل بند'),
          body: margins.when(
            loading: () => const D1Loading(),
            error: (e, _) => D1Error(
              message: staffErrorMessage(e),
              onRetry: () => ref.invalidate(quoteMarginsProvider(version)),
            ),
            data: (m) {
              if (m == null) {
                return const D1Empty(title: 'مفيش بيانات', message: 'النسخة دي ملهاش بنود.');
              }
              if (!m.canViewCost) {
                return const D1Empty(
                  title: 'الهامش مش مسموح',
                  message: 'الهامش بيتفتح للي عنده صلاحية تكلفة الشراء.',
                );
              }
              if (m.items.isEmpty) {
                return const D1Empty(title: 'مفيش بنود', message: 'النسخة دي لسه من غير بنود.');
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: D1Stat(
                          label: 'هامش العرض',
                          value: m.marginPercent == null
                              ? '—'
                              : '${formatNumberAr(m.marginPercent!.round())}٪',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: D1Stat(
                          label: 'الهامش',
                          value: m.marginEgp == null ? '—' : formatEgpAr(m.marginEgp!),
                        ),
                      ),
                    ],
                  ),
                  if (m.itemsWithoutCost > 0) ...[
                    const SizedBox(height: 8),
                    D1Card(
                      child: D1Row(
                        label: 'بنود من غير تكلفة',
                        value: formatNumberAr(m.itemsWithoutCost),
                        strong: true,
                      ),
                    ),
                  ],
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'البند وهامشه'),
                  for (final it in m.items) ...[
                    D1RowCard(
                      title: '${it['title'] ?? '—'}',
                      subtitle: _line(it),
                      status: it['cost_known'] == true
                          ? (it['margin_percent'] == null
                              ? 'الهامش مش معروف'
                              : 'هامش ${formatNumberAr((it['margin_percent'] as num).round())}٪')
                          : 'التكلفة مش مسجلة',
                      amount: it['margin_egp'] is num
                          ? formatEgpAr((it['margin_egp'] as num).toDouble())
                          : '—',
                      onTap: () => staffToast(context, 'اتجاه تجريبي: البند في الشاشة الأصلية',
                          kind: StaffToastKind.info),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// أحدث عرض ليه نسخة حالية.
  static String _newestVersion(List<Map<String, dynamic>> quotes) {
    for (final q in quotes) {
      final v = q['current_version_id'];
      if (v is String && v.isNotEmpty) return v;
    }
    return '';
  }

  /// «٣ × ١٢,٠٠٠ = ٣٦,٠٠٠» من أعمدة البند الحقيقية.
  static String _line(Map<String, dynamic> it) {
    final qty = it['qty'];
    final price = it['unit_price'];
    final total = it['line_total'];
    final parts = <String>[];
    if (qty is num) parts.add(formatNumberAr(qty));
    if (price is num) parts.add(formatEgpAr(price.toDouble()));
    var s = parts.join(' × ');
    if (total is num && total > 0) {
      s = s.isEmpty ? formatEgpAr(total.toDouble()) : '$s = ${formatEgpAr(total.toDouble())}';
    }
    return s;
  }
}

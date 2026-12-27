// اتجاه ١ — مهام الإنتاج: اللي وصل للورشة ولسه محتاج تصرف.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/num_parse.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_production_order_screen.dart';
import 'd1_widgets.dart';

class D1ProductionNotificationsScreen extends ConsumerWidget {
  const D1ProductionNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifs = ref.watch(productionNotificationsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المهام'),
      body: notifs.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(productionNotificationsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش مهام جديدة',
              message: 'أول ما يدخل أمر للورشة هيظهر هنا.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'مستني تصرف', value: formatBigCountAr(list.length)),
              const SizedBox(height: D1.gap),
              for (final n in list) ...[
                D1Card(
                  // الإشعار بيروح لأمر الشغل بتاعه من payload.request_id،
                  // وبيتعلم مقروء أول ما يتفتح.
                  onTap: () async {
                    final orderId = (_payload(n)['request_id'] ??
                            n['request_id'] ??
                            '')
                        .toString();
                    if (n['read_at'] == null) {
                      final id = intOrNull(n['id']);
                      if (id != null) {
                        try {
                          await markNotificationsRead([id]);
                        } catch (_) {
                          // القراءة مش هتمنع الفتح — الإشعار بيفضل زي ما هو.
                        }
                        ref.invalidate(productionNotificationsProvider);
                      }
                    }
                    if (orderId.isEmpty) return;
                    if (!context.mounted) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => D1ProductionOrderScreen(orderId: orderId),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      if (n['read_at'] == null) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          (_payload(n)['title_ar'] ??
                                  d1StatusAr('${n['type'] ?? ''}'))
                              .toString(),
                          style: StaffText.of(context).cardBody,
                        ),
                      ),
                    ],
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
}

/// حمولة الإشعار: العنوان جوّه payload.
Map<String, dynamic> _payload(Map<String, dynamic> row) {
  final raw = row['payload'];
  return raw is Map ? raw.cast<String, dynamic>() : const <String, dynamic>{};
}

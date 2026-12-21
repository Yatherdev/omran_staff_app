// اتجاه ١ — ملاحظات الصور: اللي على صور العميل، وإيه المستني منه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1PhotoNotesScreen extends ConsumerWidget {
  const D1PhotoNotesScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الدبابيس'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          if (d.photos.isEmpty) {
            return const D1Empty(
              title: 'مفيش صور',
              message: 'العميل مبعش صور للطلب ده.',
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Stat(label: 'صور العميل', value: '${d.photos.length}'),
                    const SizedBox(height: D1.gap),
                    for (final p in d.photos) ...[
                      D1Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((p.note ?? '').isEmpty ? 'صورة من غير ملاحظة' : p.note!,
                                style: StaffText.of(context).cardBody),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'أضف',
                action: 'أضف ملاحظة على صورة',
                reason: 'العميل بيشوف ملاحظتك ويرد عليها',
                onPressed: () => staffToast(context, 'اتجاه تجريبي', kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

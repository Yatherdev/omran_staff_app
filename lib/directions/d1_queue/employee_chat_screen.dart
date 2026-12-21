// اتجاه ١ — المحادثة: الرد في مكانه، وحالة العميل فوق.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ChatScreen extends ConsumerWidget {
  const D1ChatScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convo = ref.watch(requestConversationProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'المحادثة'),
      body: convo.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(requestConversationProvider(orderId)),
        ),
        data: (m) {
          if (m == null) {
            return const D1Empty(
              title: 'مفيش محادثة',
              message: 'أول ما العميل يبعت رسالة هتظهر هنا.',
            );
          }
          final messages = (m['messages'] as List?) ?? const [];
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    for (final r in messages)
                      if (r is Map)
                        D1Card(
                          child: Text(
                            (r['body'] ?? '').toString(),
                            style: StaffText.of(context).cardBody,
                          ),
                        ),
                    if (messages.isEmpty)
                      const D1Empty(title: 'مفيش رسايل', message: 'ابعت أول رسالة.'),
                  ],
                ),
              ),
              D1NextAction(
                action: 'رد على العميل',
                reason: 'العميل مستني رد',
                onPressed: () => staffToast(context, 'اتجاه تجريبي', kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

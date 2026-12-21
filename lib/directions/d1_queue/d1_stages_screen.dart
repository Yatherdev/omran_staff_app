// اتجاه ١ — المراحل: الطلب فين، وإيه اللي بعده.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1StagesScreen extends ConsumerWidget {
  const D1StagesScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'المراحل'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final steps = D1OrderScreen.stepsOf(d.order.status);
          final current = steps.indexWhere((s) => s.state == D1StepState.current);
          final next = current >= 0 && current < steps.length - 1
              ? steps[current + 1].label
              : null;
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    const D1SectionTitle(title: 'مسار الطلب', hint: '٥ مراحل'),
                    D1Card(child: D1StepRail(steps: steps)),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'اللي بعده'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                            label: 'المرحلة الحالية',
                            value: current >= 0 ? steps[current].label : 'غير معروفة',
                            strong: true,
                          ),
                          D1Row(label: 'المرحلة اللي بعدها', value: next ?? 'آخر مرحلة'),
                          D1Row(label: 'الحالة في القاعدة', value: d.order.status),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              D1NextAction(
                action: next == null ? 'الطلب خلص' : 'سجّل مرحلة «$next»',
                reason: next == null
                    ? 'مفيش مرحلة بعد كده'
                    : 'لما تسجلها العميل بيشوف التحديث',
                onPressed: next == null
                    ? null
                    : () => staffToast(context, 'اتجاه تجريبي: تسجيل المرحلة في الشاشة الأصلية',
                        kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

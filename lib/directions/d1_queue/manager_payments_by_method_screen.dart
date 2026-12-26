// اتجاه ١ — الفلوس بالمحفظة: المحصّل مقسوم على طريقة الدفع.
//
// managerPaymentsProvider صفوف دفعات بأعمدة حقيقية
// (amount_egp, state, method, kind, order_number, customer_name).
// الشاشة دي بتجمّع المحصّل لكل طريقة — مش بتكرر قائمة الدفعات.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_money_totals.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerPaymentsByMethodScreen extends ConsumerWidget {
  const D1ManagerPaymentsByMethodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerPaymentsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الفلوس بالمحفظة', subtitle: 'المحصّل مقسوم على طريقة الدفع'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerPaymentsProvider),
        ),
        data: (list) {
          final paid = d1SumOf(list, d1PaidStates);
          final byMethod = d1ByMethod(list, d1MethodAr);
          if (byMethod.isEmpty) {
            return const D1Empty(title: 'مفيش محصّل', message: 'التوزيع بيظهر لما دفعة تتأكد.');
          }
          final rows = byMethod.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Stat(label: 'اتحصّل', value: formatEgpAr(paid)),
              const SizedBox(height: D1.gap),
              for (final e in rows) ...[
                D1RowCard(
                  title: e.key,
                  subtitle: paid > 0
                      ? '${formatNumberAr((e.value / paid * 100).round())}٪ من المحصّل'
                      : '',
                  amount: formatEgpAr(e.value),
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

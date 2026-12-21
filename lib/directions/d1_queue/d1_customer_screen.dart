// اتجاه ١ — العميل: مين هو، وليه طلبات قبله، وإيه اللي بينكم.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1CustomerScreen extends ConsumerWidget {
  const D1CustomerScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'العميل'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final prior = d.customerId.isEmpty
              ? null
              : ref.watch(customerPriorOrdersProvider(
                  (customerId: d.customerId, orderId: orderId)));
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(label: 'الاسم', value: d.order.customerName, strong: true),
                    D1Row(label: 'الموبايل', value: d.phone, ltr: true),
                    D1Row(label: 'المكان', value: d.order.areaText),
                    D1Row(
                      label: 'طلبات سابقة',
                      value: prior == null
                          ? '—'
                          : prior.when(
                              data: (n) => switch (n) {
                                0 => 'مفيش',
                                1 => 'طلب واحد',
                                2 => 'طلبين',
                                _ => '${formatNumberAr(n)} طلبات',
                              },
                              loading: () => '…',
                              error: (_, __) => '—',
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              D1Card(
                child: Row(
                  children: [
                    Icon(Icons.history, size: 16, color: AppColors.staffLabel),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'سجل الطلبات القديمة كامل في شاشة العميل الأصلية.',
                        style: StaffText.of(context)
                            .s(12, FontWeight.w400, AppColors.staffQuietText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

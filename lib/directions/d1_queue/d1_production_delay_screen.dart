// اتجاه ١ — التأخير: التاريخ الجديد وأثره على وعد العميل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionDelayScreen extends ConsumerWidget {
  const D1ProductionDelayScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(productionOrderProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'تسجيل تأخير'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(productionOrderProvider(orderId)),
        ),
        data: (m) => Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                children: [
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(label: 'الطلب', value: (((m['order'] as Map?) ?? const {})['order_number'] ?? '').toString(), ltr: true),
                        D1Row(label: 'العميل', value: (((m['order'] as Map?) ?? const {})['customer_name'] ?? '').toString()),
                        D1Row(label: 'التسليم الحالي',
                            value: (((m['order'] as Map?) ?? const {})['delivery_date'] ?? 'مش محدد').toString(), strong: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'اللي هيحصل'),
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(label: 'تاريخ جديد', value: 'بتختاره إنت'),
                        D1Row(label: 'العقد', value: 'مايتغيرش — التاريخ على المرحلة بس'),
                        D1Row(label: 'العميل', value: 'بيشوف الموعد الجديد'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            D1NextAction(
              action: 'حدّد التاريخ الجديد',
              reason: 'عشان العميل يعرف قبل الموعد مش بعده',
              onPressed: () => staffToast(context, 'اتجاه تجريبي: الحفظ في الشاشة الأصلية',
                  kind: StaffToastKind.info),
            ),
          ],
        ),
      ),
    );
  }
}

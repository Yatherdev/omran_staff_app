// اتجاه ١ — إعادة تصنيع: الضمان بيكمل من التسليم الأول.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionRemakeScreen extends ConsumerWidget {
  const D1ProductionRemakeScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(productionOrderProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'إعادة تصنيع'),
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
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'قبل ما تبدأ الإعادة'),
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(label: 'السبب', value: 'عيب صناعة ولا استعمال خاطئ؟', strong: true),
                        D1Row(label: 'الضمان', value: 'بيكمل من التسليم الأول'),
                        D1Row(label: 'التكلفة', value: 'عيب صناعة = على الورشة'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            D1NextAction(
              action: 'سجّل سبب الإعادة',
              reason: 'عشان الضمان والتكلفة يتحسبوا صح',
              onPressed: () => staffToast(context, 'اتجاه تجريبي: التسجيل في الشاشة الأصلية',
                  kind: StaffToastKind.info),
            ),
          ],
        ),
      ),
    );
  }
}

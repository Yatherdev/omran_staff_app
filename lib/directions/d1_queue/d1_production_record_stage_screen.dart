// اتجاه ١ — تسجيل مرحلة: الصور شرط، والتاريخ بيتحسب.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionRecordStageScreen extends ConsumerWidget {
  const D1ProductionRecordStageScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(productionOrderProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'تسجيل مرحلة'),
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
                        D1Row(label: 'المرحلة الحالية',
                            value: (((m['order'] as Map?) ?? const {})['stage_name'] ?? '').toString(), strong: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: D1.gap),
                  const D1SectionTitle(title: 'المطلوب قبل الحفظ'),
                  D1Card(
                    child: Column(
                      children: [
                        D1Row(label: 'صور الشغل', value: 'مطلوبة — بتروح للعميل', strong: true),
                        D1Row(label: 'ملاحظة', value: 'اختيارية'),
                        D1Row(label: 'تاريخ التسليم', value: 'بيتحدث لو اتأخرت'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            D1NextAction(
              action: 'صوّر واحفظ',
              reason: 'من غير صور العميل مش هيشوف تحديث',
              onPressed: () => staffToast(context, 'اتجاه تجريبي: الحفظ في الشاشة الأصلية',
                  kind: StaffToastKind.info),
            ),
          ],
        ),
      ),
    );
  }
}

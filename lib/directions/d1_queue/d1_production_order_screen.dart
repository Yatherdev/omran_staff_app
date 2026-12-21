// اتجاه ١ — أمر إنتاج: المرحلة، اللي بعدها، والصور اللي هتوصل للعميل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_order_screen.dart';
import 'd1_split.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ProductionOrderScreen extends ConsumerWidget {
  const D1ProductionOrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(productionOrderProvider(orderId));
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'أمر إنتاج'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(productionOrderProvider(orderId)),
        ),
        data: (m) {
          final o = (m['order'] as Map?) ?? const {};
          final stage = (m['stage_name'] ?? o['stage_key'] ?? '').toString();
          final customer = (o['customer_name'] ?? '').toString();
          final number = (o['order_number'] ?? '').toString();
          final isLate = o['is_late'] == true;
          final steps = D1OrderScreen.stepsOf((o['status'] ?? '').toString());
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    D1SectionTitle(title: 'المرحلة', hint: stage.isEmpty ? 'مش محددة' : stage),
                    D1Card(child: D1StepRail(steps: steps)),
                    const D1SectionTitle(title: 'اللي محتاج تعمله'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'صوّر الشغل', value: 'الصور بتروح للعميل', strong: true),
                          D1Row(label: 'سجّل المرحلة', value: 'بعد التصوير'),
                          D1Row(label: 'لو فيه تأخير', value: 'سجّله بتاريخ جديد'),
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'العميل', value: customer),
                          D1Row(label: 'رقم الطلب', value: number, ltr: true),
                          D1Row(label: 'الحالة', value: isLate ? 'متأخر' : 'في الموعد'),
                        ],
                      ),
                    ),
                    D1QuickActions(actions: [
                      ('سجّل مرحلة', Icons.playlist_add_check, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                      ('ارفع صور', Icons.add_a_photo_outlined, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                      ('سجّل تأخير', Icons.schedule, () => staffToast(context,
                          'اتجاه تجريبي', kind: StaffToastKind.info)),
                    ]),
                  ],
                ),
              ),
              D1NextAction(
                action: 'صوّر وسجّل المرحلة',
                reason: 'العميل بيشوف الصور والتحديث',
                onPressed: () => staffToast(context, 'اتجاه تجريبي: التسجيل في الشاشة الأصلية',
                    kind: StaffToastKind.info),
              ),
            ],
          );
        },
      ),
    );
  }
}

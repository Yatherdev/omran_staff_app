// اتجاه ١ — مراحل التصنيع: كل مرحلة بإيه اللي بيتسجل فيها.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../presentation/staff/production/production_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_production_record_stage_screen.dart';
import 'd1_widgets.dart';

class D1ProductionStagesScreen extends ConsumerWidget {
  const D1ProductionStagesScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(productionOrderProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'المراحل'),
      body: order.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(productionOrderProvider(orderId)),
        ),
        data: (m) {
          final current = (((m['order'] as Map?) ?? const {})['stage_key'] ?? '').toString();
          const stages = [
            ('in_workshop', 'في الورشة'),
            ('manufacturing', 'تصنيع'),
            ('finishing', 'تشطيب'),
            ('assembly', 'تجميع'),
            ('handover', 'تسليم'),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              const D1SectionTitle(title: 'اختر المرحلة اللي بتسجلها'),
              for (final s in stages) ...[
                D1Card(
                  // ضغطة المرحلة بتفتح شاشة تسجيل المرحلة لنفس الطلب.
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => D1ProductionRecordStageScreen(orderId: orderId),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        s.$1 == current ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                        size: 16,
                        color: s.$1 == current ? AppColors.primary : AppColors.staffLabel,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(s.$2,
                            style: StaffText.of(context).s(13.5,
                                s.$1 == current ? FontWeight.w700 : FontWeight.w400,
                                AppColors.heading)),
                      ),
                      if (s.$1 == current)
                        Text('الحالية',
                            style: StaffText.of(context).s(11, FontWeight.w700, AppColors.primary)),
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

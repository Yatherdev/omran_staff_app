// اتجاه ١ — خامات الطلب للمدير: العميل اختار إيه، وفيه عيّنة مطلوبة ولا لأ.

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

class D1ManagerOrderMaterialsScreen extends ConsumerWidget {
  const D1ManagerOrderMaterialsScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'خامات الطلب', subtitle: 'اللي العميل اختاره'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final mats = d.materials;
          final samples = mats.where((m) => m.sampleRequested).length;
          if (mats.isEmpty) {
            return const D1Empty(
              title: 'مفيش خامات',
              message: 'العميل ماختارش خامات للطلب ده لسه.',
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
                  children: [
                    D1Card(
                      child: Row(
                        children: [
                          D1Stat(label: 'خامات', value: formatNumberAr(mats.length)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'عيّنات مطلوبة', value: formatNumberAr(samples)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    for (final m in mats) ...[
                      D1RowCard(
                        title: m.nameAr.isEmpty ? 'خامة' : m.nameAr,
                        subtitle: [
                          if (m.code.isNotEmpty) m.code,
                          if (m.manufacturerAr.isNotEmpty) m.manufacturerAr,
                          if ((m.note ?? '').isNotEmpty) m.note!,
                        ].join(' · '),
                        status: m.sampleRequested ? 'عيّنة مطلوبة' : 'مختارة',
                        amount: '',
                        onTap: () => staffToast(
                          context,
                          'بتفتح ${m.nameAr}',
                          kind: StaffToastKind.info,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'راجع',
                action: samples > 0 ? 'جهّز العيّنات' : 'راجع الخامات',
                reason: samples > 0
                    ? '${formatNumberAr(samples)} عيّنة مطلوبة'
                    : '${formatNumberAr(mats.length)} خامة مختارة',
                onPressed: () => staffToast(
                  context,
                  'بتفتح الخامات',
                  kind: StaffToastKind.info,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

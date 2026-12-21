// اتجاه ١ — مواعيد العمل: كل يوم فيه كام فتحة، وكام محجوز، وكام فاضي.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1ManagerSlotSettingsScreen extends ConsumerWidget {
  const D1ManagerSlotSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerSlotsProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'مواعيد العمل', subtitle: 'الفتحات المتاحة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(managerSlotsProvider),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return const D1Empty(
              title: 'مفيش فتحات',
              message: 'مفيش مواعيد مفتوحة في الـ١٤ يوم الجايين.',
            );
          }
          var free = 0, booked = 0;
          for (final r in rows) {
            free += ((r['free'] as num?)?.toInt() ?? 0);
            booked += ((r['booked'] as num?)?.toInt() ?? 0);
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
                          D1Stat(label: 'فتحات فاضية', value: formatNumberAr(free)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'محجوز', value: formatNumberAr(booked)),
                          const SizedBox(width: 18),
                          D1Stat(label: 'أيام', value: formatNumberAr(rows.length)),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'اليوم بيوم', hint: '١٤ يوم جاي'),
                    for (final r in rows) ...[
                      D1RowCard(
                        title: formatDateArOr('${r['day'] ?? r['date'] ?? ''}'),
                        subtitle:
                            'محجوز ${formatNumberAr((r['booked'] as num?)?.toInt() ?? 0)} من ${formatNumberAr((r['capacity'] as num?)?.toInt() ?? 0)}',
                        status: ((r['free'] as num?)?.toInt() ?? 0) > 0 ? 'فاضي' : 'كامل',
                        amount: '',
                        onTap: () => staffToast(
                          context,
                          'بتفتح فتحات ${r['day'] ?? ''}',
                          kind: StaffToastKind.info,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'افتح',
                action: 'افتح فتحات زيادة',
                reason: free == 0 ? 'المواعيد كلها محجوزة' : '${formatNumberAr(free)} فتحة فاضية',
                onPressed: () => staffToast(
                  context,
                  'بتفتح إعداد الفتحات',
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

// اتجاه ١ — العملاء: القايمة واللي محتاج تصرف عليه.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_more_repository.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../core/num_parse.dart';

class D1ManagerCustomersScreen extends ConsumerWidget {
  const D1ManagerCustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(managerCustomersProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'العملاء', subtitle: 'كل عميل وطلباته'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerCustomersProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'العميل اللي عنده شغل مفتوح بيظهر الأول.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'عملاء', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'ليهم طلبات',
                      value: formatNumberAr(
                        list.where((r) => (numOr(r['orders'])) > 0).length,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final row in list.take(30)) ...[
                D1RowCard(
                  title: '${row['full_name'] ?? row['name'] ?? '—'}',
                  subtitle: [
                    '${row['phone'] ?? ''}',
                    '${row['area'] ?? ''}',
                    'مسجل من ${formatDateArOr('${row['created_at'] ?? ''}')}',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  status: '${formatNumberAr(intOrNull(row['orders']) ?? 0)} طلب',
                  amount: '',
                  // مفيش شاشة عميل بمعرّف في الشجرة الحالية، ومش بنعرض
                  // زرار بيفتح حاجة فاضية: الصف بيتقرا ومش بيتداس.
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

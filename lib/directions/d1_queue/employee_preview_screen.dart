// اتجاه ١ — معاينة: اللي العميل هيشوفه بالظبط.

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

class D1PreviewScreen extends ConsumerWidget {
  const D1PreviewScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = ref.watch(employeeOrderUnitsProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'اللي العميل شايفه'),
      body: units.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderUnitsProvider(orderId)),
        ),
        data: (d) {
          if (d.units.isEmpty) {
            return const D1Empty(title: 'مفيش وحدات', message: 'مفيش حاجة العميل يشوفها لسه.');
          }
          final total = d.units.fold<double>(0, (s, u) => s + (u.price ?? 0));
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Column(
                  children: [
                    D1Row(label: 'العميل', value: d.customerName, strong: true),
                    D1Row(label: 'الإجمالي', value: formatEgpAr(total), strong: true),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),
              for (final u in d.units) ...[
                D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.name.isEmpty ? 'وحدة' : u.name,
                          style: StaffText.of(context).s(13.5, FontWeight.w700, AppColors.heading)),
                      const SizedBox(height: 4),
                      Text('${u.sizeText} · ${u.materialText} · ${u.colorText}',
                          style: StaffText.of(context)
                              .s(12, FontWeight.w400, AppColors.staffQuietText)),
                      const SizedBox(height: 4),
                      Text(u.price == null ? 'من غير سعر' : formatEgpAr(u.price),
                          style: StaffText.of(context).s(13, FontWeight.w700, AppColors.heading)),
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

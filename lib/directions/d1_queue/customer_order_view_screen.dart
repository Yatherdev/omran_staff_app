// اتجاه ١ — الطلب زي ما العميل بيشوفه: الوحدات، السعر، المقدم، والضمان.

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

/// نسبة المقدم زي ما بتتكتب: ٤٠ من غير كسر عشري، و٣٣٫٣ لو فيها كسر.
String _pct(double v) => v == v.roundToDouble()
    ? '${v.round()}'
    : v.toStringAsFixed(1).replaceAll('.', '٫');

class D1CustomerOrderViewScreen extends ConsumerWidget {
  const D1CustomerOrderViewScreen({super.key, this.orderId = 'r-1'});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units = ref.watch(employeeOrderUnitsProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'الطلب للعميل',
        subtitle: 'اللي العميل شايفه',
      ),
      body: units.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrderUnitsProvider(orderId)),
        ),
        data: (data) {
          if (data.units.isEmpty) {
            return const D1Empty(
              title: 'مفيش وحدات',
              message: 'الطلب لسه من غير وحدات، فالعميل مش شايف حاجة.',
            );
          }
          final d = detail.valueOrNull;
          final total = data.units.fold<double>(
            0,
            (s, u) => s + (u.price ?? 0),
          );
          // المقدم من عرض السعر نفسه (نسبته ومبلغه)، مش ٤٠٪ ثابتة:
          // العرض ممكن يكون مقسوم بأي نسبة، والعميل بيشوف اللي في العرض.
          final firstSplit = (d != null && d.paySplit.isNotEmpty)
              ? d.paySplit.first
              : null;
          final depositPct = firstSplit?.$2;
          final deposit =
              firstSplit?.$3 ??
              (depositPct != null && total > 0
                  ? total * depositPct / 100
                  : null);
          final depositLabel = depositPct == null
              ? 'المقدم'
              : 'المقدم ${toArabicDigits(_pct(depositPct))}٪';
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    D1.gutter,
                    12,
                    D1.gutter,
                    12,
                  ),
                  children: [
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.customerName.isEmpty
                                ? 'عميل'
                                : data.customerName,
                            style: StaffText.of(
                              context,
                            ).s(16, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'طلب ${data.orderNumber.isEmpty ? '—' : data.orderNumber}',
                            style: StaffText.of(
                              context,
                            ).s(12, FontWeight.w400, AppColors.staffQuietText),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              D1Stat(
                                label: 'الإجمالي',
                                value: total > 0 ? formatEgpAr(total) : '—',
                              ),
                              const SizedBox(width: 12),
                              D1Stat(
                                label: depositLabel,
                                value: deposit == null
                                    ? '—'
                                    : formatEgpAr(deposit),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: D1.gap),
                    const D1SectionTitle(title: 'الوحدات', hint: 'زي ما بتظهر'),
                    for (final u in data.units) ...[
                      D1Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.name.isEmpty ? 'وحدة' : u.name,
                              style: StaffText.of(
                                context,
                              ).s(14, FontWeight.w700, AppColors.heading),
                            ),
                            const SizedBox(height: 4),
                            D1Row(label: 'المقاس', value: u.sizeText),
                            D1Row(label: 'الخامة', value: u.materialText),
                            D1Row(label: 'اللون', value: u.colorText),
                            D1Row(
                              label: 'السعر',
                              value: (u.price ?? 0) > 0
                                  ? formatEgpAr(u.price)
                                  : '—',
                              strong: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (d != null && d.warrantyMonths != null) ...[
                      const SizedBox(height: D1.gap),
                      D1Card(
                        child: D1Row(
                          label: 'الضمان',
                          value: '${formatNumberAr(d.warrantyMonths)} شهر',
                          strong: true,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              D1NextAction(
                cta: 'ابعت',
                action: 'ابعت الطلب للعميل',
                reason: total > 0 ? 'إجمالي الطلب' : 'الطلب لسه من غير سعر',
                money: total > 0 ? formatEgpAr(total) : '',
                onPressed: () => staffToast(
                  context,
                  'الطلب اتبعت للعميل',
                  kind: StaffToastKind.ok,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

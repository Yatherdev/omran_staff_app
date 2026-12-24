// باقة العميل: كل حاجة في الطلب في شاشة واحدة، بنفس السلم اللي العميل
// شايفه في تطبيقه — المراحل، الوحدات، الفلوس، والمواصفات.
//
// الفجوة اللي بتحلها: الموظف كان لازم يفتح كذا شاشة (الطلب، الوحدات،
// المراحل) عشان يعرف العميل شايف إيه، وماكانش شايف السلم التدريجي كامل
// زي ما العميل شايفه.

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

class D1CustomerPackageScreen extends ConsumerWidget {
  const D1CustomerPackageScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    final units = ref.watch(employeeOrderUnitsProvider(orderId));

    return D1Scaffold(
      appBar: const StaffAppBar(
        title: 'باقة العميل',
        subtitle: 'نفس اللي العميل شايفه في تطبيقه',
      ),
      maxContent: 900,
      onRefresh: () async {
        ref.invalidate(employeeOrderDetailProvider(orderId));
        ref.invalidate(employeeOrderUnitsProvider(orderId));
        try {
          await ref.read(employeeOrderDetailProvider(orderId).future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
      },
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          final u = units.valueOrNull;
          final total = u?.quoteTotal ?? o.total;
          final paid = u?.paid ?? o.paid;
          final remaining = total - paid;
          final ladder = _ladder(d);

          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 24),
            children: [
              // ── ٠) مين الطلب ده ───────────────────────────────────────
              D1Card(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.customerName.isEmpty ? 'عميل' : o.customerName,
                            style: StaffText.of(context)
                                .s(17, FontWeight.w700, AppColors.heading),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${o.orderNumber} · ${o.stageLabel}',
                            style: StaffText.of(context).s(
                                12, FontWeight.w400, AppColors.staffQuietText),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.staffQuiet,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        formatEgpAr(total),
                        style: StaffText.of(context)
                            .s(13, FontWeight.w700, AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),

              // ── ١) السلم التدريجي زي العميل ──────────────────────────
              const D1SectionTitle(
                  title: 'السلم', hint: 'نفس المراحل وبنفس الترتيب'),
              D1Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    D1StepRail(steps: ladder),
                    const SizedBox(height: 10),
                    Text(
                      _ladderHint(d),
                      style: StaffText.of(context)
                          .s(12, FontWeight.w400, AppColors.staffQuietText),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),

              // ── ٢) الباقة: الوحدات وأسعارها ──────────────────────────
              const D1SectionTitle(
                  title: 'الباقة', hint: 'الوحدات اللي في الطلب وسعر كل واحدة'),
              D1Card(
                child: Column(
                  children: [
                    if (u != null && u.units.isNotEmpty)
                      for (final unit in u.units)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: D1Row(
                            label: unit.name.isEmpty ? 'وحدة' : unit.name,
                            value: unit.price == null
                                ? 'من غير سعر'
                                : formatEgpAr(unit.price!),
                          ),
                        )
                    else
                      D1Row(
                        label: 'الوحدات',
                        value: o.sizeText.isEmpty ? 'مش متحدد' : o.sizeText,
                      ),
                    const Divider(height: 18),
                    D1Row(label: 'الإجمالي', value: formatEgpAr(total)),
                    D1Row(label: 'اتدفع', value: formatEgpAr(paid)),
                    D1Row(label: 'الباقي', value: formatEgpAr(remaining)),
                  ],
                ),
              ),
              const SizedBox(height: D1.gap),

              // ── ٣) الدفعات: نفس تقسيم العرض ──────────────────────────
              if (d.paySplit.isNotEmpty) ...[
                const D1SectionTitle(
                    title: 'الدفعات', hint: 'نفس تقسيم العرض اللي العميل وافق عليه'),
                D1Card(
                  child: Column(
                    children: [
                      for (final p in d.paySplit)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: D1Row(
                            label: p.$1,
                            value: p.$3 != null
                                ? formatEgpAr(p.$3!)
                                : (p.$2 != null
                                    ? '${formatCountAr(p.$2!.round())}٪'
                                    : '—'),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: D1.gap),
              ],

              // ── ٤) المواصفات ─────────────────────────────────────────
              const D1SectionTitle(title: 'المواصفات', hint: 'اللي العميل طلبه'),
              D1Card(
                child: Column(
                  children: [
                    D1Row(
                      label: 'الوحدة',
                      value: o.categoryName.isEmpty ? 'مش متحدد' : o.categoryName,
                    ),
                    D1Row(
                      label: 'المقاسات',
                      value: _sizeText(d),
                    ),
                    D1Row(label: 'المنطقة', value: o.areaText),
                    if (d.warrantyMonths != null)
                      D1Row(
                        label: 'الضمان',
                        value: '${formatCountAr(d.warrantyMonths!)} شهر',
                      ),
                    if (d.notes.trim().isNotEmpty)
                      D1Row(label: 'ملاحظات', value: d.notes.trim()),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// سلم العميل في تطبيقه: تلات مراحل بس — التصنيع، التشطيب، التسليم.
  /// مراحل ما قبل التصنيع (استلام/مراجعة/عرض/تعاقد) العميل مش بيشوفها،
  /// فمابتتحطش هنا عشان الشاشة تقول نفس اللي هو شايفه بالظبط.
  static const _customerStages = ['التصنيع', 'التشطيب', 'التسليم'];

  /// الحالة من سجل الورشة لو موجود، وإلا من حالة الطلب نفسها.
  List<D1Step> _ladder(EmployeeOrderDetail d) {
    final recorded = <String, String>{
      for (final s in d.stageSteps)
        if (_customerStages.contains(s.$1)) s.$1: s.$2,
    };
    if (recorded.length >= 2) {
      return [
        for (final name in _customerStages)
          D1Step(
            name,
            recorded[name] == 'done'
                ? D1StepState.done
                : recorded[name] == null
                    ? D1StepState.next
                    : D1StepState.current,
          ),
      ];
    }
    final index = switch (d.order.status) {
      'contracted' || 'in_production' => 0,
      'ready_for_delivery' => 2,
      'delivered' || 'closed' => 3,
      _ => -1,
    };
    return [
      for (var i = 0; i < _customerStages.length; i++)
        D1Step(
          _customerStages[i],
          i < index
              ? D1StepState.done
              : i == index
                  ? D1StepState.current
                  : D1StepState.next,
        ),
    ];
  }

  String _ladderHint(EmployeeOrderDetail d) {
    final ladder = _ladder(d);
    final done = ladder.where((s) => s.state == D1StepState.done).length;
    if (done == ladder.length) return 'كل المراحل خلصت.';
    if (done == 0) return 'التصنيع لسه مبدأش.';
    return 'خلص ${formatCountAr(done)} من ${formatCountAr(ladder.length)} مراحل.';
  }

  String _sizeText(EmployeeOrderDetail d) {
    final w = d.widthCm;
    final dep = d.depthCm;
    final h = d.heightCm;
    if (w == null && dep == null && h == null) return 'مش متحدد';
    String n(double? v) =>
        v == null ? '—' : formatCountAr(v.round());
    return 'العرض ${n(w)} · العمق ${n(dep)} · الارتفاع ${n(h)} سم';
  }
}

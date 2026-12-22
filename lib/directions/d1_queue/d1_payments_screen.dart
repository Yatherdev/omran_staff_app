// اتجاه ١ — الفلوس: عمودين (الأرقام) و(السياسة + إجراءات).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_flow_screens.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_money_rules.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_money_totals.dart';
import 'd1_tokens.dart';
import 'd1_split.dart';
import 'd1_contract_screen.dart';
import 'd1_record_payment_screen.dart';
import 'd1_retry.dart';
import 'd1_states.dart';
import 'd1_widgets.dart';
import '../../core/num_parse.dart';

class D1PaymentsScreen extends ConsumerWidget {
  const D1PaymentsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(employeeOrderDetailProvider(orderId));
    // حركة الطلب: فيها الدفعات بأرقامها (`id`) والإثباتات — اللازمة لتسجيل دفعة.
    final flow = ref.watch(orderFlowProvider(orderId)).valueOrNull;
    final payments = flow?.payments ?? const <Map<String, dynamic>>[];
    final proofs = flow?.proofs ?? const <Map<String, dynamic>>[];
    // التحصيل مفتاح `record_payment`. اللي مش معاه المفتاح بيشوف الأرقام
    // والسياسة، ومش بيشوف زرار بيفشل.
    final canRecord = staffSessionNow(ref)?.can('record_payment') ?? false;
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الفلوس'),
      body: detail.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
        ),
        data: (d) {
          final o = d.order;
          // النسب من نسخة العرض نفسها (مش أرقام مكتوبة في الشاشة).
          // لو العرض مش محددها، بنقولها بدل ما نخترع ٤٠/٣٠/٣٠.
          final pcts = [for (final p in d.paySplit) p.$2];
          final hasSplit = pcts.length == 3 && pcts.every((x) => x != null);
          final split = paymentSplitFor(
              hasSplit ? pcts.first!.round() : null);
          final deposit = hasSplit
              ? (d.paySplit.first.$3 ?? o.total * pcts.first! / 100)
              : 0.0;
          final deliveryDue = hasSplit
              ? (d.paySplit.last.$3 ?? o.total * pcts.last! / 100)
              : 0.0;
          final remaining = o.total - o.paid;
          final depositMissing = deposit - o.paid;
          final next = o.total <= 0
              ? 'سعّر الطلب الأول'
              : (o.paid <= 0
                  ? (hasSplit
                      ? 'سجّل دفعة التعاقد (${formatNumberAr(split.first)}٪)'
                      : 'سجّل دفعة التعاقد')
                  : (remaining > 0 ? 'تابع التحصيل' : 'خلص — مفيش متبقي'));
          return Column(
            children: [
              Expanded(
                child: D1Split(
                  primary: [
                    Row(
                      children: [
                        D1Stat(
                          label: 'المدفوع',
                          value: formatEgpAr(o.paid),
                          tone: o.paid > 0 ? D1StatTone.good : D1StatTone.neutral,
                        ),
                        const SizedBox(width: 8),
                        D1Stat(
                          label: 'الناقص',
                          value: remaining > 0 ? formatEgpAr(remaining) : 'خلص',
                          tone: remaining > 0 ? D1StatTone.bad : D1StatTone.good,
                        ),
                      ],
                    ),
                    D1SectionTitle(
                        title: 'تفصيل الدفعة',
                        hint: hasSplit
                            ? 'مقدم ${split.first}٪ · '
                                '${split.making}٪ تنفيذ · ${split.delivery}٪ تسليم'
                            : 'النسب مش متحددة في العرض'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(label: 'إجمالي الطلب', value: formatEgpAr(o.total), strong: true),
                          if (!hasSplit)
                            // من غير النسب بنقول السبب والحل، مش بنخترع ٤٠/٣٠/٣٠.
                            D1Row(
                              label: 'الدفعات',
                              value: 'مش متحددة في العرض — حدّدها من محرر العرض',
                            )
                          else ...[
                            for (final p in d.paySplit)
                              D1Row(
                                label: p.$2 == null
                                    ? p.$1
                                    : '${p.$1} (${formatNumberAr(p.$2)}٪)',
                                value: p.$3 == null
                                    ? 'مش متحدد'
                                    : formatEgpAr(p.$3),
                              ),
                            D1Row(
                              label: 'ناقص من المقدم',
                              value: depositMissing > 0
                                  ? formatEgpAr(depositMissing)
                                  : 'مكمّل',
                            ),
                            D1Row(
                                label: 'المتبقي عند التسليم',
                                value: formatEgpAr(deliveryDue)),
                          ],
                        ],
                      ),
                    ),
                  ],
                  secondary: [
                    // إثباتات العميل: المرجع والصورة والحالة، والمراجعة من هنا.
                    // من غير الشاشة دي الموظف مبيشوفش الإثبات أبدًا.
                    D1SectionTitle(
                        title: 'إثباتات الدفع',
                        hint: proofs.isEmpty
                            ? 'مفيش إثبات مرفوع'
                            : '${formatCountAr(proofs.length)} إثبات'),
                    D1Card(
                      child: proofs.isEmpty
                          ? Text(
                              'العميل مبعبتش إثبات لسه. لما يرفع صورة ورقم عملية '
                              'هيظهروا هنا للمراجعة.',
                              style: StaffText.of(context).cardBody,
                            )
                          : Column(
                              children: [
                                for (final pr in proofs)
                                  _ProofRow(
                                    orderId: orderId,
                                    proof: pr,
                                    paymentLabel: _paymentLabel(
                                        payments, '${pr['payment_id']}'),
                                  ),
                              ],
                            ),
                    ),
                    const D1SectionTitle(title: 'إزاي بتتسجل', hint: 'الطريق'),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('١. العميل بيحوّل ويبعت الإثبات',
                              style: StaffText.of(context).cardBody),
                          const SizedBox(height: 4),
                          Text('٢. المدير بيراجع الإثبات',
                              style: StaffText.of(context).cardBody),
                          const SizedBox(height: 4),
                          Text('٣. الطلب بيتعلّم مدفوع وتقدر تكمّل',
                              style: StaffText.of(context).cardBody),
                        ],
                      ),
                    ),
                    const D1SectionTitle(title: 'إجراءات سريعة'),
                    D1QuickActions(actions: [
                      ('سجّل دفعة', Icons.add_card,
                          () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      D1RecordPaymentScreen(orderId: orderId),
                                ),
                              )),
                      ('شوف العقد', Icons.description_outlined,
                          () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => D1ContractScreen(orderId: orderId),
                                ),
                              )),
                    ]),
                  ],
                ),
              ),
              D1NextAction(
                cta: 'سجّل الدفعة',
                action: next,
                reason: !canRecord
                    ? 'التحصيل مش من صلاحيتك — كلّم الخبير أو المدير'
                    : remaining > 0
                        ? 'عشان الطلب يتحرك لازم الدفعة تتسجل'
                        : 'الفلوس مكملة',
                onPressed: canRecord && remaining > 0
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                D1RecordPaymentScreen(orderId: orderId),
                          ),
                        )
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// سطر إثبات دفع: المرجع والحالة والزرار اللي يفتح المراجعة (موافقة/رفض بسبب).
class _ProofRow extends StatelessWidget {
  const _ProofRow({
    required this.orderId,
    required this.proof,
    required this.paymentLabel,
  });

  final String orderId;
  final Map<String, dynamic> proof;
  final String paymentLabel;

  @override
  Widget build(BuildContext context) {
    final state = '${proof['state'] ?? ''}';
    final stateAr = switch (state) {
      'approved' => 'مقبول',
      'rejected' => 'مرفوض',
      _ => 'مستني مراجعة',
    };
    final reference = '${proof['reference'] ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => EmployeeProofReviewScreen(
              orderId: orderId,
              proof: proof,
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            border: Border.all(color: AppColors.staffBorder),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.receipt_long_outlined,
                  size: 18, color: AppColors.staffLabel),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(paymentLabel,
                        style: StaffText.of(context)
                            .s(12.5, FontWeight.w700, AppColors.heading)),
                    Text(
                      reference.isEmpty ? 'من غير رقم عملية' : 'رقم العملية: $reference',
                      style: StaffText.of(context).s(
                          11.5, FontWeight.w400, AppColors.staffQuietText),
                    ),
                  ],
                ),
              ),
              Text(stateAr,
                  style: StaffText.of(context).s(11.5, FontWeight.w700,
                      state == 'approved'
                          ? AppColors.staffOkText
                          : state == 'rejected'
                              ? AppColors.staffBadText
                              : AppColors.staffLabel)),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_left, size: 18, color: AppColors.staffLabel),
            ],
          ),
        ),
      ),
    );
  }
}

/// اسم الدفعة اللي الإثبات راكب عليها: مقدم/تنفيذ/تسليم بمبلغها.
String _paymentLabel(List<Map<String, dynamic>> payments, String paymentId) {
  for (final p in payments) {
    if ('${p['id']}' != paymentId) continue;
    final kind = switch ('${p['kind']}') {
      'deposit' => 'الدفعة الأولى',
      'making' => 'الدفعة التانية',
      'delivery' => 'الدفعة التالتة',
      'balance' => 'الباقي',
      _ => 'دفعة',
    };
    final amount = numOrNull(p['amount_egp']) ?? 0;
    return '$kind · ${formatEgpAr(amount)}';
  }
  return 'دفعة';
}

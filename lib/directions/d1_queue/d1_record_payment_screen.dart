// اتجاه ١ — تسجيل دفعة: دفعة واحدة، طريقة واحدة، ومبلغ الباقي بيتحسب قدامك.
//
// الفجوة اللي بتحلها: التسجيل كان شيتين متتاليين (اختار الدفعة، اختار الطريقة)
// من غير ما تشوف المبلغ اللي هيتسجل ولا الباقي بعده، ومن غير أي مرجع أو إثبات.
// هنا: كل حاجة عن الدفعة في شاشة واحدة، والأرقام بتتحدّث قبل التأكيد.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import '../../core/num_parse.dart';

/// الطرق المسموحة في `staff_mark_payment_paid` — نفس اللي القاعدة بتقبله.
const List<(String, String)> d1PaymentMethods = [
  ('vodafone_cash', 'فودافون كاش'),
  ('instapay', 'انستاباي'),
  ('cash_at_workshop', 'كاش في الورشة'),
];

String d1PaymentKindAr(String kind) => switch (kind) {
      'deposit' => 'الدفعة الأولى',
      'making' => 'الدفعة التانية',
      'delivery' => 'الدفعة التالتة',
      'balance' => 'الباقي',
      _ => 'دفعة',
    };

class D1RecordPaymentScreen extends ConsumerStatefulWidget {
  const D1RecordPaymentScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<D1RecordPaymentScreen> createState() =>
      _D1RecordPaymentScreenState();
}

class _D1RecordPaymentScreenState extends ConsumerState<D1RecordPaymentScreen> {
  String? _paymentId;
  String? _method;
  bool _busy = false;
  final TextEditingController _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// الباقي على الدفعة: المبلغ ناقص اللي اتقبض منها.
  double _remainingOf(Map<String, dynamic> p) =>
      (numOrNull(p['amount_egp']) ?? 0) - (numOrNull(p['paid_egp']) ?? 0);

  Future<void> _save(List<Map<String, dynamic>> payments) async {
    final id = _paymentId;
    final method = _method;
    if (id == null) {
      staffToast(context, 'اختار الدفعة اللي بتتسجل الأول',
          kind: StaffToastKind.error);
      return;
    }
    if (method == null) {
      staffToast(context, 'اختار طريقة الدفع — القاعدة بترفض من غيرها',
          kind: StaffToastKind.error);
      return;
    }
    final chosen = payments.where((p) => '${p['id']}' == id).firstOrNull;
    final left = chosen == null ? 0.0 : _remainingOf(chosen);
    final amount = numOrNull(_amount.text.trim());
    if (amount == null || amount <= 0) {
      staffToast(context, 'اكتب المبلغ اللي اتقبض فعلًا',
          kind: StaffToastKind.error);
      return;
    }
    if (amount > left) {
      staffToast(context, 'المبلغ أكبر من الباقي على الدفعة (${formatEgpAr(left)})',
          kind: StaffToastKind.error);
      return;
    }
    setState(() => _busy = true);
    try {
      await staffMarkPaymentPaid(paymentId: id, method: method, amount: amount);
      ref.invalidate(orderFlowProvider(widget.orderId));
      ref.invalidate(employeeOrderDetailProvider(widget.orderId));
      if (!mounted) return;
      staffToastOk(context, 'الدفعة اتسجلت');
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      staffToast(context, staffErrorMessage(e), kind: StaffToastKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(orderFlowProvider(widget.orderId));
    final detail = ref.watch(employeeOrderDetailProvider(widget.orderId));
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'تسجيل دفعة'),
      body: flow.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(orderFlowProvider(widget.orderId)),
        ),
        data: (f) {
          final open = [
            for (final p in f.payments)
              if ('${p['state']}' != 'paid' && '${p['state']}' != 'cancelled') p,
          ];
          final paid = [
            for (final p in f.payments)
              if ('${p['state']}' == 'paid') p,
          ];
          final total = detail.valueOrNull?.order.total ?? 0;
          final paidNow = paid.fold<double>(
              0, (a, p) => a + (numOrNull(p['amount_egp']) ?? 0));
          final chosen = open.where((p) => '${p['id']}' == _paymentId).firstOrNull;
          final chosenAmount = numOrNull(_amount.text.trim()) ??
              (chosen == null ? 0 : _remainingOf(chosen));
          final afterPaid = paidNow + chosenAmount;
          final afterLeft = total - afterPaid;

          if (open.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(D1.gutter),
              children: [
                D1Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مفيش دفعة مستحقة على الطلب',
                          style: StaffText.of(context)
                              .s(14, FontWeight.w700, AppColors.heading)),
                      const SizedBox(height: 4),
                      Text(
                        'كل الدفعات المسجلة على الطلب اتدفعت أو اتلغت. لو العميل '
                        'دفع مبلغ زيادة، ده استرداد أو تعديل على العرض.',
                        style: StaffText.of(context).cardBody,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(D1.gutter),
                  children: [
                    const D1SectionTitle(
                        title: 'الدفعة اللي بتتسجل', hint: 'اختار واحدة'),
                    D1Card(
                      child: Column(
                        children: [
                          for (final p in open)
                            _PaymentChoice(
                              label: d1PaymentKindAr('${p['kind']}'),
                              amount: formatEgpAr(
                                  numOrNull(p['amount_egp']) ?? 0),
                              methodAr: d1MethodAr('${p['method'] ?? ''}'),
                              remaining: (numOrNull(p['paid_egp']) ?? 0) > 0
                                  ? 'الباقي ${formatEgpAr(_remainingOf(p))}'
                                  : '',
                              stateAr: switch ('${p['state']}') {
                                'under_review' => 'مستني مراجعة',
                                'rejected' => 'مرفوضة',
                                _ => 'مستحقة',
                              },
                              selected: '${p['id']}' == _paymentId,
                              onTap: () => setState(() {
                                _paymentId = '${p['id']}';
                                final m = '${p['method'] ?? ''}';
                                _method = m.isEmpty ? null : m;
                                _amount.text =
                                    _remainingOf(p).toStringAsFixed(0);
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const D1SectionTitle(
                        title: 'طريقة الدفع', hint: '٣ طرق مسموحة'),
                    D1Card(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final m in d1PaymentMethods)
                            StaffChip(
                              label: m.$2,
                              selected: _method == m.$1,
                              onTap: () => setState(() => _method = m.$1),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const D1SectionTitle(
                        title: 'المبلغ المقبوض', hint: 'اللي اتقبض فعلًا'),
                    D1Card(
                      child: TextField(
                        controller: _amount,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'المبلغ',
                          hintText: 'مثال: 5000',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const D1SectionTitle(
                        title: 'الأرقام بعد التسجيل', hint: 'بتتحسب قدامك'),
                    D1Card(
                      child: Column(
                        children: [
                          D1Row(
                              label: 'المبلغ اللي هيتسجل',
                              value: chosenAmount > 0
                                  ? formatEgpAr(chosenAmount)
                                  : 'اختار الدفعة',
                              strong: true),
                          D1Row(
                              label: 'المدفوع دلوقتي',
                              value: formatEgpAr(paidNow)),
                          D1Row(
                              label: 'المدفوع بعد التسجيل',
                              value: formatEgpAr(afterPaid),
                              strong: true),
                          D1Row(
                              label: 'الباقي بعد التسجيل',
                              value: afterLeft > 0
                                  ? formatEgpAr(afterLeft)
                                  : 'خلص',
                              strong: afterLeft > 0),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    D1Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline,
                                  size: 16, color: AppColors.accent),
                              const SizedBox(width: 6),
                              Text('رقم العملية وصورة الإثبات',
                                  style: StaffText.of(context)
                                      .s(12.5, FontWeight.w600, AppColors.heading)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'بييجوا من العميل مع الدفعة، وبيظهروا في «الفلوس» تحت '
                            '«إثباتات الدفع» — بتقبلها أو ترفضها بسبب مكتوب. '
                            'الكاش في الورشة بيتسجل من غير رقم عملية.',
                            style: StaffText.of(context).cardBody,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.staffCard,
                  border: Border(top: BorderSide(color: AppColors.staffBorder)),
                ),
                padding: const EdgeInsets.fromLTRB(D1.gutter, 10, D1.gutter, 12),
                child: SafeArea(
                  top: false,
                  child: StaffButton(
                    label: 'سجّل الدفعة',
                    onPressed: _busy ? null : () => _save(open),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PaymentChoice extends StatelessWidget {
  const _PaymentChoice({
    required this.label,
    required this.amount,
    required this.methodAr,
    required this.remaining,
    required this.stateAr,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String amount;
  final String methodAr;
  final String remaining;
  final String stateAr;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.06) : AppColors.inputFill,
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.staffBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18,
                color: selected ? AppColors.primary : AppColors.staffLabel),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: StaffText.of(context)
                          .s(13, FontWeight.w700, AppColors.heading)),
                  Text(
                      remaining.isEmpty
                          ? '$methodAr · $stateAr'
                          : '$methodAr · $stateAr · $remaining',
                      style: StaffText.of(context)
                          .s(11.5, FontWeight.w400, AppColors.staffQuietText)),
                ],
              ),
            ),
            Text(amount,
                style: StaffText.of(context)
                    .s(13, FontWeight.w700, AppColors.heading)),
          ],
        ),
      ),
    );
  }
}

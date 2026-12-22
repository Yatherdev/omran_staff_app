import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../../../core/formatters.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_money_rules.dart';
import '../staff_scaffold.dart';
import 'employee_repository.dart';
import '../staff_photo_gallery.dart';

import '../staff_toast.dart';
import '../../../core/num_parse.dart';
// ---------------------------------------------------------------------------
// Shared flow provider: contract + payments + delivery for one order.
class EmployeeContractScreen extends ConsumerWidget {
  const EmployeeContractScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(orderFlowProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = detail?.order;
    return StaffAsyncScaffold<OrderFlow>(
      value: flow,
      title: 'العقد',
      loadingRows: 4,
      onClose: staffClose(context),
      onRetry: () => ref.invalidate(orderFlowProvider(orderId)),
      subtitleOf: (f) =>
          f.contract?['contract_number']?.toString() ?? o?.orderNumber ?? '',
      children: (f) {
        final c = f.contract;
        final signed = c?['signed_at'] != null;
        // الفلوس من مصدرها: العقد، والدفعات الفعلية.
        final _total = orderTotal(
            contract: c, quotesTotal: o?.total.toDouble() ?? 0);
        final _deposit = depositAmount(
          payments: f.payments,
          contract: c,
          percent: f.depositPercent.toDouble(),
          total: _total,
        );
        // المطلوب ناقص المدفوع، ولو مفيش صف مقدم خالص يبقى لسه مستني.
        final depositRows = [
          for (final p in f.payments)
            if (p['kind'] == 'deposit') p,
        ];
        final depositCancelled = depositRows.isNotEmpty &&
            depositRows.every((p) => p['state'] == 'cancelled');
        final depositPaid = depositRows
            .where((p) => p['state'] == 'paid')
            .fold<double>(
                0, (s, p) => s + (numOrNull(p['amount_egp']) ?? 0));
        final depositRequired = depositRows.isEmpty
            ? _deposit
            : depositRows.fold<double>(
                0, (s, p) => s + (numOrNull(p['amount_egp']) ?? 0));
        final depositDue = c == null ? depositRequired - depositPaid : 0.0;
        return [
          if (c == null)
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (depositDue > 0) ...[
                      // العقد مش بيتعمل غير بعد ما المقدم يتسجل.
                      StaffNote(
                        text: depositCancelled
                            ? 'المقدم ملغي — رجّعه من الدفعات الأول، '
                                'وبعده العقد بيتعمل.'
                            : (depositRows.isEmpty
                                ? 'مفيش دفعة مقدم على الطلب لسه — '
                                    'لازم تتولد من اعتماد العرض الأول.'
                                : 'مستني دفع المقدم — العقد بيتعمل بعد ما '
                                    'الدفعة الأولى تتسجل مدفوعة.'),
                        kind: StaffNoteKind.amber,
                      ),
                      const SizedBox(height: 8),
                      StaffKeyValueCard(rows: [
                        StaffKeyValue(
                            label: 'المقدم المطلوب',
                            value: staffMoneyAr(depositRequired)),
                        StaffKeyValue(
                            label: 'المدفوع',
                            value: staffMoneyAr(depositPaid)),
                        StaffKeyValue(
                            label: 'الباقي من المقدم',
                            value: staffMoneyAr(depositDue)),
                      ]),
                      const SizedBox(height: 8),
                    ] else
                      const Text('لسه مفيش عقد — اعمله من عرض السعر المقبول',
                          style: TextStyle(fontFamily: 'IBMPlexSansArabic')),
                    const SizedBox(height: 12),
                    StaffButton(
                      label: 'اعمل العقد',
                      onPressed: depositDue > 0
                          ? null
                          : () async {
                              try {
                                await staffIssueOrderContract(orderId);
                                ref.invalidate(orderFlowProvider(orderId));
                                if (context.mounted) {
                                  staffToastOk(context, 'العقد اتعمل');
                                }
                              } catch (e) {
                                if (context.mounted) staffToastError(context, e);
                              }
                            },
                    ),
                  ],
                ),
              )
            else ...[
              StaffKeyValueCard(
                title: 'العقد',
                rows: [
                  StaffKeyValue(
                      label: 'العقد',
                      value:
                          joinParts([c['contract_number'], o?.orderNumber])),
                  StaffKeyValue(
                      label: 'الحالة',
                      value: signed ? 'موقّع' : 'بانتظار توقيع العميل'),
                  StaffKeyValue(
                      label: 'القيمة', value: staffMoneyAr(_total)),
                  StaffKeyValue(
                      label: 'المقدمة', value: staffMoneyAr(_deposit)),
                  StaffKeyValue(
                      label: 'الباقي', value: staffMoneyAr(_total - _deposit)),
                  StaffKeyValue(label: 'الضمان', value: warrantyMonthsAr(detail?.warrantyMonths)),
                ],
              ),
              const SizedBox(height: 16),
              const StaffKeyValueCard(
                title: 'نص الضمان في العقد',
                rows: [
                  StaffKeyValue(
                    label: '',
                    value:
                        'الضمان يغطي عيوب الصناعة والخامات لمدة الضمان المذكورة أعلاه، ولا يغطي سوء الاستخدام أو التلف الناتج عن الاستعمال الخاطئ أو أي تعديلات بتتعمل على المنتج من خارج شركتنا.',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (signed)
                StaffKeyValueCard(
                  title: '',
                  rows: [
                    StaffKeyValue(
                        label: 'وقّع',
                        value: c['signed_at']?.toString() ?? ''),
                    StaffKeyValue(
                        label: 'التسليم المتوقع',
                        value: c['delivery_date']?.toString() ?? ''),
                  ],
                )
              else
                StaffButton(
                  label: 'ابعت تذكير للعميل',
                  kind: StaffButtonKind.secondary,
                  onPressed: () async {
                    try {
                      await staffSendContractReminder(orderId);
                      if (context.mounted) {
                        staffToastOk(context, 'اتبعت تذكير للعميل');
                      }
                    } catch (e) {
                      if (context.mounted) staffToastError(context, e);
                    }
                  },
                ),
            ],
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// E-16 / E-17 المدفوعات + مراجعة الإثبات
// ---------------------------------------------------------------------------

class EmployeePaymentsScreen extends ConsumerWidget {
  const EmployeePaymentsScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(orderFlowProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    final o = detail?.order;
    return StaffAsyncScaffold<OrderFlow>(
      value: flow,
      title: 'المدفوعات',
      loadingRows: 4,
      onClose: staffClose(context),
      subtitleOf: (f) =>
          o == null ? '' : '${o.orderNumber} · ${o.customerName}',
      children: (f) {
        final paid = f.payments
            .where((p) => p['state'] == 'paid')
            .fold<double>(0, (s, p) => s + (numOrNull(p['amount_egp']) ?? 0));
        final proofByPayment = {
          for (final pr in f.proofs) pr['payment_id']: pr,
        };
        final deposits = f.payments.where((p) =>
            p['kind'] == 'deposit' &&
            p['state'] != 'paid' &&
            p['state'] != 'cancelled');
        final deposit = deposits.isEmpty ? null : deposits.first;
        return [
          for (final p in f.payments)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StaffCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${paymentKindAr(p['kind']?.toString())} · ${staffMoneyAr(numOrNull(p['amount_egp']))}',
                              style: StaffText.of(context).cardTitle,
                            ),
                          ),
                          StaffStatusChip(
                            label: switch (p['state']) {
                              'paid' => 'مدفوع',
                              'under_review' => 'تحت المراجعة',
                              'rejected' => 'مرفوض',
                              _ => 'مستحق',
                            },
                            tone: p['state'] == 'paid'
                                ? StaffChipTone.green
                                : p['state'] == 'under_review'
                                    ? StaffChipTone.amber
                                    : StaffChipTone.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${paymentMethodAr(p['method']?.toString())} · '
                        '${formatDateAr((p['paid_at'] ?? p['created_at'])?.toString())}',
                        style: StaffText.of(context).cardKey,
                      ),
                      if (proofByPayment[p['id']] != null &&
                          p['state'] == 'under_review')
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: StaffButton(
                            label: 'راجع الإثبات',
                            kind: StaffButtonKind.secondary,
                            expand: false,
                            onPressed: () =>
                                Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => EmployeeProofReviewScreen(
                                orderId: orderId,
                                proof: proofByPayment[p['id']]!,
                              ),
                            )),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (deposit != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: StaffButton(
                  label: 'سجّل العربون مدفوع كاش',
                  kind: StaffButtonKind.secondary,
                  onPressed: () async {
                    try {
                      await staffMarkPaymentPaid(
                        paymentId: deposit['id'].toString(),
                        method: 'cash_at_workshop',
                      );
                      ref.invalidate(orderFlowProvider(orderId));
                      if (context.mounted) {
                        staffToastOk(context, 'اتسجل العربون مدفوع');
                      }
                    } catch (e) {
                      if (context.mounted) staffToastError(context, e);
                    }
                  },
                ),
              ),
            StaffKeyValueCard(
              title: 'الحساب',
              rows: [
                StaffKeyValue(
                    label: 'إجمالي الطلب', value: staffMoneyAr(o?.total)),
                StaffKeyValue(label: 'مدفوع', value: staffMoneyAr(paid)),
                StaffKeyValue(
                    label: 'الباقي',
                    value: o?.total == null ? '—' : staffMoneyAr(o!.total - paid)),
                StaffKeyValue(
                    label: 'نسبة المقدمة',
                    value: '٪${f.depositPercent} · من الإعدادات'),
              ],
            ),
        ];
      },
    );
  }

}

class EmployeeProofReviewScreen extends ConsumerStatefulWidget {
  const EmployeeProofReviewScreen({
    super.key,
    required this.orderId,
    required this.proof,
  });
  final String orderId;
  final Map<String, dynamic> proof;

  @override
  ConsumerState<EmployeeProofReviewScreen> createState() =>
      _EmployeeProofReviewScreenState();
}

class _EmployeeProofReviewScreenState
    extends ConsumerState<EmployeeProofReviewScreen> {
  bool _busy = false;
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _review(bool approve) async {
    final reason = _reason.text.trim();
    if (!approve && reason.isEmpty) {
      staffToast(context, 'اكتب سبب الرفض الأول — العميل هيقراه',
          kind: StaffToastKind.error);
      return;
    }
    setState(() => _busy = true);
    try {
      await staffReviewPaymentProof(
        proofId: widget.proof['id'].toString(),
        approve: approve,
        reason: approve ? null : reason,
      );
      ref.invalidate(orderFlowProvider(widget.orderId));
      if (mounted) Navigator.of(context).maybePop();
    } catch (e) {
      if (mounted) {
        staffToast(context, 'حصل خطأ: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.proof;
    return StaffScaffold(
      appBar: StaffAppBar(
        title: 'مراجعة إثبات الدفع',
        subtitle: p['reference']?.toString() ?? '',
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: StaffBody(children: [
        StaffKeyValueCard(
          title: 'إثبات التحويل',
          rows: [
            StaffKeyValue(label: 'المرجع', value: p['reference']?.toString() ?? '—'),
            StaffKeyValue(label: 'الحالة', value: p['state']?.toString() ?? ''),
          ],
        ),
        const SizedBox(height: 16),
        StaffRemotePhotoGrid(
          bucket: 'payment-proofs',
          paths: [
            if ((p['storage_path'] as String?)?.isNotEmpty ?? false)
              p['storage_path'] as String,
          ],
          captions: const ['إثبات التحويل · اضغط على الصورة للتكبير'],
          crossAxisCount: 2,
          emptyLabel: 'مفيش صورة مرفوعة على الدفعة دي',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _reason,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'سبب الرفض (مطلوب لو هترفض) — العميل بيشوفه',
          ),
        ),
        const SizedBox(height: 16),
        StaffButton(
          label: 'اعتمد الدفعة',
          onPressed: _busy ? null : () => _review(true),
        ),
        const SizedBox(height: 8),
        StaffButton(
          label: 'ارفض · لازم سبب الرفض',
          kind: StaffButtonKind.secondary,
          onPressed: _busy ? null : () => _review(false),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// E-18 مراحل التصنيع (read-only)
// ---------------------------------------------------------------------------


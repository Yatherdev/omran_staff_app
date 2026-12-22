import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../manager/manager_more_repository.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_labels.dart';
import 'employee_repository.dart';

import '../staff_toast.dart';
import '../../../core/num_parse.dart';

// ---------------------------------------------------------------------------
// Shared flow provider: contract + payments + delivery for one order.
class EmployeeStagesScreen extends ConsumerWidget {
  const EmployeeStagesScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffAsyncScaffold<EmployeeOrderDetail>(
      value: d,
      title: 'مراحل التصنيع',
      loadingRows: 4,
      onClose: staffClose(context),
      onRetry: () => ref.invalidate(employeeOrderDetailProvider(orderId)),
      subtitleOf: (detail) => detail.order.orderNumber,
      children: (detail) {
        return [
          StaffKeyValueCard(
            title: 'المراحل',
            rows: [
              for (final s in detail.stageSteps)
                StaffKeyValue(
                  label: s.$1,
                  value: s.$2 == 'done' ? 'تم' : 'مستنية',
                ),
            ],
          ),
          const SizedBox(height: 16),
          const StaffNote(
            text: 'المراحل للعرض بس · التحديث من حساب الإنتاج وبيظهر للعميل فورًا.',
          ),
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// E-19 / E-20 التسليم
// ---------------------------------------------------------------------------

/// التسليم مقفول لحد ما الصور تتحمّل ويبان إن فيه صورة واحدة على الأقل.
bool deliveryNeedsPhotos(int? photoCount) => photoCount == null || photoCount <= 0;

class EmployeeDeliveryScreen extends ConsumerWidget {
  const EmployeeDeliveryScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(orderFlowProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
    // التسليم لازم يكون معاه صورة واحدة على الأقل من الموقع.
    final photoCount = ref.watch(orderPhotoCountProvider(orderId)).valueOrNull;
    final noPhotos = deliveryNeedsPhotos(photoCount);
    final o = detail?.order;
    return StaffAsyncScaffold<OrderFlow>(
      value: flow,
      title: 'تسجيل التسليم',
      loadingRows: 4,
      onClose: staffClose(context),
      titleOf: (f) => f.delivery != null ? 'تم التسليم' : 'تسجيل التسليم',
      subtitleOf: (f) =>
          f.delivery != null
              ? (o?.orderNumber ?? '')
              : o == null
                  ? ''
                  : '${o.orderNumber} · ${o.customerName}',
      children: (f) {
        final paid = f.payments
            .where((p) => p['state'] == 'paid')
            .fold<double>(
                0,
                (s, p) =>
                    s + (numOrNull(p['amount_egp']) ?? 0));
        final total = o?.total;
        final remaining = total == null ? null : total - paid;
        final d = f.delivery;
        if (d != null) {
          final outstanding = deliveryOutstanding(
            recorded: numOrNull(d['outstanding_amount_egp']) ?? 0,
            remaining: remaining ?? 0,
          );
          return [
            const StaffNote(
              text: 'التسليم اتسجل — العميل شاف الطلب مقفول.',
              kind: StaffNoteKind.green,
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'التسليم',
              rows: [
                StaffKeyValue(label: 'الطلب', value: o?.orderNumber ?? ''),
                StaffKeyValue(
                    label: 'اتسلّم',
                    value: formatDateAr(d['delivered_at']?.toString())),
                StaffKeyValue(
                  label: 'الضمان يبدأ',
                  value: formatDateAr(d['warranty_start']?.toString()),
                ),
                StaffKeyValue(
                    label: 'مدة الضمان',
                    value: warrantyMonthsAr(detail?.warrantyMonths)),
                if (d['rating'] != null)
                  StaffKeyValue(
                      label: 'تقييم العميل', value: '★ ${d['rating']}'),
              ],
            ),
            if (d['review'] != null) ...[
              const SizedBox(height: 8),
              StaffNote(text: '«${d['review']}»'),
            ],
            if (outstanding > 0) ...[
              const SizedBox(height: 16),
              _UnpaidDeliveryReview(
                orderId: orderId,
                delivery: d,
                outstanding: outstanding,
              ),
            ],
          ];
        }
        return [
          StaffKeyValueCard(
              title: 'التسليم',
              rows: [
                StaffKeyValue(
                    label: 'المستلم', value: o?.customerName ?? ''),
                StaffKeyValue(
                  label: 'الضمان',
                  value:
                      '${warrantyMonthsAr(detail?.warrantyMonths)} · يبدأ عند التسليم',
                ),
              ],
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'الحساب',
              rows: [
                StaffKeyValue(
                    label: 'إجمالي الطلب', value: staffMoneyAr(o?.total)),
                StaffKeyValue(label: 'مدفوع', value: staffMoneyAr(paid)),
                StaffKeyValue(
                    label: 'الباقي عند التسليم',
                    value: remaining == null ? '—' : staffMoneyAr(remaining)),
              ],
            ),
            if ((remaining ?? 0) > 0) ...[
              const SizedBox(height: 8),
              const StaffNote(
                text: 'الباقي لسه متحصّلش · التسليم بيتسجل عادي، وبعده '
                    'بتطلب مراجعة المدير وتكتب إذنه وسببه، والقرار الأخير ليك.',
              ),
            ],
            const SizedBox(height: 24),
            if (detail?.warrantyMonths != null &&
                (detail!.warrantyMonths! < 6 || detail.warrantyMonths! > 60)) ...[
              const StaffNote(
                text: 'مدة الضمان لازم تكون من ٦ شهور لـ٥ سنين — '
                    'ظبّطها في العرض الأول قبل تسجيل التسليم.',
                kind: StaffNoteKind.amber,
              ),
              const SizedBox(height: 8),
            ],
            if (noPhotos) ...[
              const StaffNote(
                text: 'التسليم بيتسجل بعد ما ترفع صور التسليم من الموقع — '
                    'ارفع صورة واحدة على الأقل الأول.',
              ),
              const SizedBox(height: 8),
            ],
            StaffButton(
              label: 'سجّل التسليم',
              onPressed: noPhotos ||
                      (detail?.warrantyMonths != null &&
                          (detail!.warrantyMonths! < 6 ||
                              detail.warrantyMonths! > 60))
                  ? null
                  : () async {
                try {
                  await staffRecordDelivery(
                    orderId,
                    warrantyMonths: detail?.warrantyMonths,
                  );
                  ref.invalidate(orderFlowProvider(orderId));
                  if (context.mounted) {
                    staffToastOk(context, 'التسليم اتسجل');
                  }
                } catch (e) {
                  if (context.mounted) staffToastError(context, e);
                }
              },
            ),
            const SizedBox(height: 8),
          ];
      },
    );
  }
}

/// مراجعة تسليم فيه باقي: طلب المراجعة، ملاحظات المدير، والقرار النهائي للموظف.
class _UnpaidDeliveryReview extends ConsumerStatefulWidget {
  const _UnpaidDeliveryReview({
    required this.orderId,
    required this.delivery,
    required this.outstanding,
  });

  final String orderId;
  final Map<String, dynamic> delivery;
  final double outstanding;

  @override
  ConsumerState<_UnpaidDeliveryReview> createState() =>
      _UnpaidDeliveryReviewState();
}

class _UnpaidDeliveryReviewState extends ConsumerState<_UnpaidDeliveryReview> {
  final _reason = TextEditingController();
  String? _authoriserId;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(orderFlowProvider(widget.orderId));
      if (mounted) staffToastOk(context, done);
    } catch (e) {
      if (mounted) staffToastError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.delivery;
    final deliveryId = d['id'].toString();
    final decision = d['decision'] as String?;
    final notes = d['review_notes'] as String?;
    final requestedAt = d['review_requested_at'];

    if (decision != null) {
      return StaffNote(
        kind:
            decision == 'approved' ? StaffNoteKind.green : StaffNoteKind.amber,
        text: decision == 'approved'
            ? 'التسليم مع باقي اتقبل · القرار مسجل باسمك.'
            : 'التسليم مع باقي اترفض · القرار مسجل باسمك.',
      );
    }

    if (d['reviewed_by'] != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaffCard(
            title: 'ملاحظات المدير',
            child: Text(
              notes == null || notes.trim().isEmpty
                  ? 'راجع من غير ملاحظات.'
                  : notes,
              style: StaffText.of(context).cardBody,
            ),
          ),
          const SizedBox(height: 12),
          StaffButtonRow(children: [
            StaffButton(
              label: 'ارفض',
              kind: StaffButtonKind.secondary,
              onPressed: _busy
                  ? null
                  : () => _run(
                        () => staffDecideUnpaidDelivery(
                          deliveryId: deliveryId,
                          approve: false,
                          reason: 'الباقي متحصّلش',
                        ),
                        'اتسجل الرفض',
                      ),
            ),
            StaffButton(
              label: 'اعتمد التسليم',
              onPressed: _busy
                  ? null
                  : () => _run(
                        () => staffDecideUnpaidDelivery(
                          deliveryId: deliveryId,
                          approve: true,
                        ),
                        'اتسجل القرار',
                      ),
            ),
          ]),
        ],
      );
    }

    if (requestedAt != null) {
      return const StaffNote(text: 'مستني مراجعة المدير.');
    }

    final staff = ref.watch(managerStaffProvider).valueOrNull ?? const [];
    final managers = [
      for (final m in staff)
        if ((m['roles'] as List? ?? const [])
            .any((r) => r == 'owner' || r == 'management'))
          m,
    ];
    return StaffCard(
      title: 'طلب مراجعة المدير',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'الباقي ${staffMoneyAr(widget.outstanding)} · اكتب مين أذن بالباقي وليه.',
            style: StaffText.of(context).cardKey,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _authoriserId,
            decoration: const InputDecoration(hintText: 'الإذن من'),
            items: [
              for (final m in managers)
                DropdownMenuItem(
                  value: m['profile_id'].toString(),
                  child: Text(m['name']?.toString() ?? ''),
                ),
            ],
            onChanged: (v) => setState(() => _authoriserId = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reason,
            maxLines: 2,
            decoration:
                const InputDecoration(hintText: 'سبب التسليم قبل التحصيل'),
          ),
          const SizedBox(height: 12),
          StaffButton(
            label: 'اطلب مراجعة المدير',
            onPressed: _busy
                ? null
                : () {
                    if (_authoriserId == null || _reason.text.trim().isEmpty) {
                      staffToast(context, 'اختار اللي أذن واكتب السبب',
                          kind: StaffToastKind.error);
                      return;
                    }
                    _run(
                      () => staffRequestDeliveryReview(
                        deliveryId: deliveryId,
                        outstanding: widget.outstanding,
                        authoriserId: _authoriserId!,
                        reason: _reason.text.trim(),
                      ),
                      'طلب المراجعة اتبعت للمدير',
                    );
                  },
          ),
        ],
      ),
    );
  }
}

/// الباقي عند التسليم: العمود بيتكتب وقت طلب المراجعة، فقبل كده بنحسبه من
/// الدفعات. صفر في الحالتين معناه مفيش باقي.
double deliveryOutstanding({required double recorded, required double remaining}) =>
    recorded > 0 ? recorded : (remaining > 0 ? remaining : 0.0);

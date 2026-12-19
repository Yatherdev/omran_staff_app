import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_overlays.dart';
import '../staff_photo_gallery.dart';
import '../staff_labels.dart';
import 'employee_repository.dart';

import '../staff_toast.dart';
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
      subtitleOf: (detail) => detail.order.orderNumber,
      children: (detail) {
        final o = detail.order;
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

class EmployeeDeliveryScreen extends ConsumerWidget {
  const EmployeeDeliveryScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(orderFlowProvider(orderId));
    final detail = ref.watch(employeeOrderDetailProvider(orderId)).valueOrNull;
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
            .fold<double>(0, (s, p) => s + ((p['amount_egp'] as num?)?.toDouble() ?? 0));
        final remaining = (o?.total ?? 0) - paid;
        if (f.delivery != null) {
          // E-20 تم التسليم
          final d = f.delivery!;
          return [
            const StaffNote(
              text: 'التسليم اتسجل — التوقيع والصورة اتحفظوا · والعميل شاف الطلب مقفول.',
              kind: StaffNoteKind.green,
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'التسليم',
              rows: [
                StaffKeyValue(label: 'الطلب', value: o?.orderNumber ?? ''),
                StaffKeyValue(
                    label: 'اتسلّم',
                    value: d['delivered_at']?.toString() ?? ''),
                StaffKeyValue(
                  label: 'الضمان يبدأ',
                  value: d['warranty_start']?.toString() ?? '—',
                ),
                StaffKeyValue(
                    label: 'مدة الضمان',
                    value: warrantyMonthsAr(detail?.warrantyMonths)),
                if (d['rating'] != null)
                  StaffKeyValue(
                      label: 'تقييم العميل', value: '★ ${d['rating']}'),
              ],
            ),
            if ((d['signature_path'] as String?)?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              const StaffSectionHeader(title: 'توقيع العميل'),
              const SizedBox(height: 8),
              StaffRemotePhotoGrid(
                bucket: 'request-media',
                paths: [d['signature_path'] as String],
                captions: const ['توقيع العميل على التسليم'],
                crossAxisCount: 2,
              ),
            ],
            if (d['review'] != null) ...[
              const SizedBox(height: 8),
              StaffNote(text: '«${d['review']}»'),
            ],
          ];
        }
        final unpaid = remaining > 0;
        return [
          StaffKeyValueCard(
              title: 'التسليم',
              rows: [
                StaffKeyValue(
                    label: 'المستلم', value: o?.customerName ?? ''),
                StaffKeyValue(
                  label: 'الضمان',
                  value:
                      '${warrantyMonthsAr(detail?.warrantyMonths)} · يبدأ عند التسليم · للقراءة بس',
                ),
              ],
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text: 'التوقيع على التسليم بيوصل من تطبيق العميل، '
                  'وبيظهر هنا أول ما يسجّله.',
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'الحساب والاستثناء',
              rows: [
                StaffKeyValue(label: 'إجمالي الطلب', value: staffMoneyAr(o?.total)),
                StaffKeyValue(label: 'مدفوع', value: staffMoneyAr(paid)),
                StaffKeyValue(
                    label: 'الباقي عند التسليم', value: staffMoneyAr(remaining)),
                if (unpaid) ...[
                  StaffKeyValue(label: 'إذن من', value: ''),
                  StaffKeyValue(label: 'السبب', value: ''),
                ],
              ],
            ),
            if (unpaid) ...[
              const SizedBox(height: 8),
              const StaffNote(
                text: 'الباقي مش مدفوع · مينفعش تسجّل التسليم من غير إذن وسبب',
              ),
            ],
            const SizedBox(height: 24),
            StaffButton(
              label: unpaid ? 'اطلب مراجعة المدير' : 'سجّل التسليم',
              onPressed: () async {
                if (unpaid) {
                  final d = f.delivery;
                  // delivery not recorded yet — request review needs a
                  // delivery row; record first is the employee's call.
                  // Use the RPC only when a delivery exists.
                  staffToast(context, 'سجّل التسليم الأول عشان تطلب المراجعة', kind: StaffToastKind.info);
                } else {
                  await staffRecordDelivery(
                    orderId,
                    warrantyMonths: detail?.warrantyMonths,
                  );
                  ref.invalidate(orderFlowProvider(orderId));
                }
              },
            ),
            const SizedBox(height: 8),
          ];
      },
    );
  }

}

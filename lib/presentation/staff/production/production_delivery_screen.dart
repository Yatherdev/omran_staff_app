import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../theme/staff_type.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'production_repository.dart';

import '../staff_toast.dart';
// ---------------------------------------------------------------------------
// P-08/09/10 التسليم
// ---------------------------------------------------------------------------

class ProductionDeliveryScreen extends ConsumerStatefulWidget {
  const ProductionDeliveryScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<ProductionDeliveryScreen> createState() =>
      _ProductionDeliveryScreenState();
}

class _ProductionDeliveryScreenState
    extends ConsumerState<ProductionDeliveryScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(productionOrderProvider(widget.orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'تسليم الأمر',
      loadingRows: 3,
      onClose: staffClose(context),
      titleOf: (m) {
        if (m['delivery'] != null) return 'تم التسليم';
        final c = m['contract'] as Map?;
        final paid = (m['paid'] as num?)?.toDouble() ?? 0;
        final total = (c?['total_egp'] as num?)?.toDouble() ?? 0;
        final reviewed =
            (m['delivery'] as Map?)?['review_requested_at'] != null;
        return total - paid > 0 && !reviewed
            ? 'تسليم الأمر · طلب مراجعة'
            : 'تسليم الأمر';
      },
      subtitleOf: (m) =>
          '${(m['order'] as Map)['order_number']} · ${m['customer_name'] ?? ''}',
      children: (m) {
        final o = m['order'] as Map;
        final delivery = m['delivery'] as Map?;
        final c = m['contract'] as Map?;
        final paid = (m['paid'] as num?)?.toDouble() ?? 0;
        final total = (c?['total_egp'] as num?)?.toDouble() ?? 0;
        final outstanding = total - paid;
        final warranty = (o['warranty_months'] as num?)?.toInt();
        final needsReview = outstanding > 0;

        if (delivery != null) {
          // P-10 تم التسليم
          return [
            StaffKeyValueCard(
              title: 'تفاصيل التسليم',
              rows: [
                StaffKeyValue(
                    label: 'الأمر', value: o['order_number']?.toString() ?? ''),
                StaffKeyValue(
                    label: 'العميل',
                    value: m['customer_name']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'التاريخ',
                    value: delivery['delivered_at']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'البداية الضمان',
                    value:
                        '${delivery['warranty_months'] ?? warranty ?? '—'} شهر'),
              ],
            ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'رجوع لأوامر التصنيع',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ];
        }

        // P-08/09: request review or decide
        final reviewed = delivery?['review_requested_at'] != null;
        return [
          StaffKeyValueCard(
              title: 'الطلب',
              rows: [
                StaffKeyValue(
                    label: 'العميل',
                    value:
                        '${m['customer_name'] ?? ''} · ${m['phone'] ?? ''}'),
                StaffKeyValue(label: 'العنوان', value: m['area']?.toString() ?? '—'),
              ],
            ),
            const SizedBox(height: 12),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الضمان والباقي', style: StaffText.cardTitle),
                  const SizedBox(height: 8),
                  StaffKeyValue(
                      label: 'مدة الضمان',
                      value: warranty == null ? '—' : '$warranty شهر'),
                  StaffKeyValue(
                      label: 'الباقي', value: formatEgpAr(outstanding)),
                ],
              ),
            ),
            if (needsReview) ...[
              const SizedBox(height: 8),
              const StaffNote(
                text:
                    'فيه باقي · لازم مراجعة المدير الأول. المدير بيبعت ملاحظاته، والقرار النهائي ليك انت.',
              ),
            ],
            const SizedBox(height: 16),
            if (needsReview && !reviewed)
              StaffButton(
                label: 'اطلب مراجعة المدير',
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          // delivery row doesn't exist yet — request review
                          // happens through staff_request_delivery_review
                          // after staff_record_delivery creates the row.
                          // For now record with outstanding then request.
                          final did = await Supabase.instance.client.rpc(
                              'staff_record_delivery',
                              params: {
                                'p_request_id': widget.orderId,
                                'p_signature_path': null,
                                'p_warranty_months': warranty,
                              });
                          await Supabase.instance.client.rpc(
                              'staff_request_delivery_review',
                              params: {
                                'p_delivery_id': did,
                                'p_outstanding_amount_egp':
                                    outstanding,
                                'p_unpaid_authoriser': null,
                                'p_unpaid_reason':
                                    'العميل هيدفع الباقي لاحقًا',
                              });
                          ref.invalidate(
                              productionOrderProvider(widget.orderId));
                        } catch (e) {
                          if (context.mounted) {
                            staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                          }
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
              )
            else if (needsReview && reviewed)
              StaffButtonRow(children: [
                Expanded(
                  child: StaffButton(
                    label: 'وافق وسجّل',
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            try {
                              await Supabase.instance.client.rpc(
                                  'staff_decide_unpaid_delivery',
                                  params: {
                                    'p_delivery_id':
                                        delivery?['id']?.toString() ?? '',
                                    'p_decision': 'approved',
                                    'p_reason': null,
                                  });
                              ref.invalidate(productionOrderProvider(
                                  widget.orderId));
                            } catch (e) {
                              if (context.mounted) {
                                staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                              }
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StaffButton(
                    label: 'ارفض',
                    kind: StaffButtonKind.destructive,
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            try {
                              await Supabase.instance.client.rpc(
                                  'staff_decide_unpaid_delivery',
                                  params: {
                                    'p_delivery_id':
                                        delivery?['id']?.toString() ?? '',
                                    'p_decision': 'refused',
                                    'p_reason': null,
                                  });
                              ref.invalidate(productionOrderProvider(
                                  widget.orderId));
                            } catch (e) {
                              if (context.mounted) {
                                staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                              }
                            } finally {
                              if (mounted) setState(() => _busy = false);
                            }
                          },
                  ),
                ),
              ])
            else
              StaffButton(
                label: 'سجّل التسليم',
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          await Supabase.instance.client.rpc(
                              'staff_record_delivery',
                              params: {
                                'p_request_id': widget.orderId,
                                'p_signature_path': null,
                                'p_warranty_months': warranty,
                              });
                          ref.invalidate(
                              productionOrderProvider(widget.orderId));
                        } catch (e) {
                          if (context.mounted) {
                            staffToast(context, 'فشل: ${staffErrorMessage(e)}', kind: StaffToastKind.error);
                          }
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
              ),
        ];
      },
    );
  }

  static void _noop() {}
}


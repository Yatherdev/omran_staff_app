import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'manager_followup_repository.dart';

import '../staff_toast.dart';
// ---------------------------------------------------------------------------
// M-44/45/46/47 التسليم
// ---------------------------------------------------------------------------

class ManagerUnpaidDeliveriesScreen extends ConsumerWidget {
  const ManagerUnpaidDeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dels = ref.watch(managerDeliveriesProvider);
    final list0 = dels.valueOrNull ?? const <Map<String, dynamic>>[];
    final queue0 = list0
        .where((d) =>
            (d['outstanding_amount_egp'] as num? ?? 0) > 0 &&
            d['review_requested_at'] != null)
        .toList();
    final total0 = queue0.fold<double>(
        0,
        (s, d) =>
            s + ((d['outstanding_amount_egp'] as num?)?.toDouble() ?? 0));
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: dels,
      title: 'طلبات فيها باقي',
      subtitle: 'مراجعة',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerDeliveriesProvider),
      children: (list) {
        final queue = list
            .where((d) =>
                (d['outstanding_amount_egp'] as num? ?? 0) > 0 &&
                d['review_requested_at'] != null)
            .toList();
        final total = queue.fold<double>(
            0,
            (s, d) =>
                s + ((d['outstanding_amount_egp'] as num?)?.toDouble() ?? 0));
        return [
            StaffKpiStrip(items: [
              StaffKpi(
                  label: 'مستنية مراجعتك',
                  value: formatNumberAr(queue.length)),
              StaffKpi(label: 'إجمالي الباقي', value: formatEgpAr(total)),
            ]),
            const SizedBox(height: 16),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الأمر', flex: 2),
                StaffTableColumn(header: 'الطلب', flex: 3),
                StaffTableColumn(header: 'الباقي', flex: 2),
              ],
              rows: [
                for (final d in queue)
                  [
                    staffCellCode(context, d['order_number']?.toString() ?? '—'),
                    staffCellName(context, d['customer_name']?.toString() ?? '—'),
                    staffCellAmount(context, formatEgpAr(
                        (d['outstanding_amount_egp'] as num?)?.toDouble())),
                  ],
              ],
              onRowTap: (i) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManagerDeliveryReviewScreen(
                      deliveryId: queue[i]['id'].toString()),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const StaffNote(
              text:
                  'الموظف بيطلب المراجعة · انت بتقرا وتبعت ملاحظاتك · والقرار النهائي للموظف.',
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

/// M-46 مراجعة تسليم فيه باقي
class ManagerDeliveryReviewScreen extends ConsumerStatefulWidget {
  const ManagerDeliveryReviewScreen({super.key, required this.deliveryId});
  final String deliveryId;

  @override
  ConsumerState<ManagerDeliveryReviewScreen> createState() =>
      _ManagerDeliveryReviewScreenState();
}

class _ManagerDeliveryReviewScreenState
    extends ConsumerState<ManagerDeliveryReviewScreen> {
  final _notes = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dels = ref.watch(managerDeliveriesProvider);
    final list0 = dels.valueOrNull ?? const <Map<String, dynamic>>[];
    final d0 = list0.firstWhere((x) => x['id'] == widget.deliveryId,
        orElse: () => const {});
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: dels,
      title: 'مراجعة تسليم فيه باقي',
      subtitle: d0['order_number']?.toString() ?? '',
      loadingRows: 3,
      children: (list) {
        final d = list.firstWhere((x) => x['id'] == widget.deliveryId,
            orElse: () => const {});
        if (d.isEmpty) {
          return const [StaffEmptyState(title: 'التسليم مش موجود')];
        }
        final outstanding =
            (d['outstanding_amount_egp'] as num?)?.toDouble() ?? 0;
        final paid = (d['paid'] as num?)?.toDouble() ?? 0;
        return [
            StaffKeyValueCard(
              title: 'طلب مراجعة',
              rows: [
                StaffKeyValue(
                    label: 'الطلب',
                    value:
                        '${d['order_number']} · ${d['customer_name']}'),
                StaffKeyValue(
                    label: 'الباقي', value: formatEgpAr(outstanding)),
                StaffKeyValue(
                    label: 'إجمالي الطلب',
                    value:
                        '${formatEgpAr(paid + outstanding)} · مدفوع ${formatEgpAr(paid)}'),
                StaffKeyValue(
                    label: 'ميعاد التسليم',
                    value: d['delivered_at']?.toString() ?? '—'),
              ],
            ),
            const SizedBox(height: 12),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ملاحظاتك', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  Text(
                    'خلّي العميل يوقّع على إيصال الباقي، وصوّر الإيصال مع صور التسليم.',
                    style: TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: context.sizes.f(13)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notes,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        hintText: 'ملاحظاتك للموظف · هيقراها قبل ما يقرر'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'انت مش بتسجّل التسليم · الموظف هو اللي بيوافق ويسجّل، والسجل بيحمل الاتنين.',
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'ابعتها للموظف',
                  onPressed: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          try {
                            await Supabase.instance.client.rpc(
                                'staff_review_unpaid_delivery',
                                params: {
                                  'p_delivery_id': widget.deliveryId,
                                  'p_notes': _notes.text.trim(),
                                });
                            ref.invalidate(managerDeliveriesProvider);
                            if (context.mounted) Navigator.of(context).pop();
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
                  label: 'رجوع',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ]),
        ];
      },
    );
  }

  static void _noop() {}
}

/// M-47 تم التسليم
class ManagerDeliveredScreen extends ConsumerWidget {
  const ManagerDeliveredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dels = ref.watch(managerDeliveriesProvider);
    final list0 = dels.valueOrNull ?? const <Map<String, dynamic>>[];
    final delivered0 =
        list0.where((d) => d['delivered_at'] != null).toList();
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: dels,
      title: 'تم التسليم',
      subtitle: 'كل التسليمات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerDeliveriesProvider),
      children: (list) {
        final delivered =
            list.where((d) => d['delivered_at'] != null).toList();
        return [
            StaffCountRow(span: staffCountSpan(context, [
              ('${delivered.length} تسليم', true),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطلب', flex: 2),
                StaffTableColumn(header: 'العميل', flex: 3),
                StaffTableColumn(header: 'التاريخ', flex: 2),
                StaffTableColumn(header: 'التقييم', flex: 1),
              ],
              rows: [
                for (final d in delivered)
                  [
                    staffCellCode(context, d['order_number']?.toString() ?? '—'),
                    staffCellName(context, d['customer_name']?.toString() ?? '—'),
                    staffCellText(context, d['delivered_at']?.toString() ?? '—'),
                    staffCellText(context, 
                        d['rating'] != null ? '${d['rating']} من ٥' : '—'),
                  ],
              ],
            ),
        ];
      },
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-48 الضمانات
// ---------------------------------------------------------------------------

class ManagerWarrantiesScreen extends ConsumerWidget {
  const ManagerWarrantiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warranties = ref.watch(managerWarrantiesProvider);
    final list0 = warranties.valueOrNull ?? const <Map<String, dynamic>>[];
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: warranties,
      title: 'الضمانات',
      subtitle: '${list0.length} سارية',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerWarrantiesProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} سارية', true),
          ])),
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'الأمر', flex: 2),
              StaffTableColumn(header: 'المشروع · المدة', flex: 3),
              StaffTableColumn(header: 'الحالة', flex: 2),
            ],
            rows: [
              for (final d in list)
                [
                  staffCellCode(context, d['order_number']?.toString() ?? '—'),
                  staffCellName(context, 
                      '${d['customer_name'] ?? ''}',
                      secondary:
                          '${d['warranty_months'] ?? '—'} شهر · حتى ${d['warranty_end'] ?? '—'}'),
                  const StaffStatusChip(
                      label: 'سارية', tone: StaffChipTone.green),
                ],
            ],
          ),
          const SizedBox(height: 12),
          const StaffNote(
            text:
                'المدة بيختارها الموظف في عرض السعر · ضد عيوب الصناعة والخامات — لا يغطي سوء الاستخدام.',
          ),
      ],
    );
  }

  static void _noop() {}
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import 'employee_status_change_screen.dart';
import '../staff_customer_order_view.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_photo_gallery.dart';
import '../staff_toast.dart';
import 'employee_flow_screens.dart';
import 'employee_orders_screen.dart' show EmployeeOrderCard;
import '../../../directions/d1_queue/d1_quote_editor.dart';
import 'employee_review_replies_screen.dart';
import 'employee_review_screens.dart';
import 'employee_stages_screens.dart';
import 'employee_repository.dart';
import 'employee_space_photos.dart';

/// E-03: الطلبات الجديدة — untouched assigned orders, oldest first.
class EmployeeNewOrdersScreen extends ConsumerWidget {
  const EmployeeNewOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeOrdersProvider);
    return StaffAsyncScaffold<List<EmployeeOrder>>(
      value: async,
      title: 'الطلبات الجديدة',
      loadingRows: 4,
      onRetry: () => ref.invalidate(employeeOrdersProvider),
      subtitleOf: (orders) =>
          '${orders.where((o) => o.untouched).length} مستنية',
      children: (orders) {
        final fresh = orders.where((o) => o.untouched).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return [
          StaffCountRow(span: staffCountSpan(context, [
              ('${fresh.length} طلبات جديدة عليك', true),
              (' · الأقدم الأول', false),
            ])),
            if (fresh.isEmpty)
              const StaffEmptyState(title: 'مفيش طلبات جديدة')
            else
              for (final o in fresh)
                EmployeeOrderCard(
                  order: o,
                  actionLabel: 'افتح الطلب',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => EmployeeIntakeScreen(orderId: o.id),
                  )),
                ),
            const StaffNote(
              text:
                  'الطلب بيتنقل للمنتهى أول ما تبدأ فيه · ويفضل مقروء عندك.',
            ),
        ];
      },
    );
  }

}

/// E-04: طلب جديد — read-only intake before the review flow.
class EmployeeIntakeScreen extends ConsumerWidget {
  const EmployeeIntakeScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffAsyncScaffold<EmployeeOrderDetail>(
      value: async,
      title: 'طلب جديد',
      loadingRows: 4,
      onClose: staffClose(context),
      subtitleOf: (d) =>
          'وصل ${d.order.createdAt.hour}:${d.order.createdAt.minute} · من تطبيق العميل',
      children: (d) {
        final o = d.order;
        return [
          StaffKeyValueCard(
              title: 'العميل',
              rows: [
                StaffKeyValue(label: 'العميل', value: o.customerName),
                StaffKeyValue(label: 'الموبايل', value: d.phone),
                StaffKeyValue(label: 'المدينة', value: o.areaText),
                StaffKeyValue(
                  label: 'وصل',
                  value:
                      'اليوم ${o.createdAt.hour}:${o.createdAt.minute.toString().padLeft(2, '0')}',
                ),
              ],
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'الطلب والصور',
              rows: [
                StaffKeyValue(label: 'النوع', value: o.categoryName),
                StaffKeyValue(
                  label: 'المقاس (سم)',
                  value: [
                    if (d.widthCm != null) 'الطول ${dimensionAr(d.widthCm!)}',
                    if (d.depthCm != null) 'العرض ${dimensionAr(d.depthCm!)}',
                    if (d.heightCm != null) 'الارتفاع ${dimensionAr(d.heightCm!)}',
                  ].join(' × '),
                ),
                if (d.notes.isNotEmpty)
                  StaffKeyValue(label: 'ملاحظات العميل', value: d.notes),
              ],
            ),
            StaffJourneyV2Card(
              level: d.level,
              placeReady: d.placeReady,
              budgetBand: d.budgetBand,
              needs: d.needs,
              priorities: d.priorities,
            ),
            if (d.fieldGroups.isNotEmpty) ...[
              const SizedBox(height: 8),
              StaffFieldGroupsCard(groups: d.fieldGroups),
            ],
            const SizedBox(height: 8),
            EmployeeSpacePhotosSection(photos: d.photos),
            StaffRemotePhotoGrid(
              paths: [
                for (final p in d.photos)
                  if (p.kind != 'place') p.path
              ],
              captions: [
                for (final p in d.photos)
                  if (p.kind != 'place') p.caption
              ],
              crossAxisCount: 3,
              emptyLabel: 'مفيش صور من العميل على الطلب ده',
            ),
            const SizedBox(height: 24),
            StaffButton(
              label: 'ابدأ المعاينة',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => EmployeePreviewScreen(orderId: orderId),
              )),
            ),
            if (!_noRejectStatuses.contains(d.order.status)) ...[
              const SizedBox(height: 8),
              StaffButton(
                label: 'رجّع للمراجعة بسبب',
                kind: StaffButtonKind.secondary,
                onPressed: () => _rejectRequest(context, ref, orderId),
              ),
            ],
            const SizedBox(height: 8),
          ];
      },
    );
  }

}

/// E-13: الطلب — order hub, read-only summary.
class EmployeeOrderHubScreen extends ConsumerWidget {
  const EmployeeOrderHubScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(employeeOrderDetailProvider(orderId));
    return StaffAsyncScaffold<EmployeeOrderDetail>(
      value: async,
      title: 'الطلب',
      loadingRows: 4,
      onClose: staffClose(context),
      subtitleOf: (d) => d.order.orderNumber,
      children: (d) {
        final o = d.order;
        return [
          StaffKeyValueCard(
              title: 'العميل',
              rows: [
                StaffKeyValue(label: 'العميل', value: o.customerName),
                StaffKeyValue(label: 'الموبايل', value: d.phone),
                StaffKeyValue(label: 'العنوان', value: o.areaText),
              ],
            ),
            const SizedBox(height: 16),
            StaffKeyValueCard(
              title: 'البيانات',
              rows: [
                StaffKeyValue(
                    label: 'الطلب',
                    value: '${o.orderNumber} · ${o.categoryName}'),
                StaffKeyValue(
                  label: 'المقاس (سم)',
                  value: [
                    if (d.widthCm != null) 'الطول ${dimensionAr(d.widthCm!)}',
                    if (d.depthCm != null) 'العرض ${dimensionAr(d.depthCm!)}',
                    if (d.heightCm != null) 'الارتفاع ${dimensionAr(d.heightCm!)}',
                  ].join(' × '),
                ),
                StaffKeyValue(
                    label: 'السعر', value: formatEgpAr(o.total)),
                if (o.stageLabel.isNotEmpty)
                  StaffKeyValue(label: 'المرحلة', value: o.stageLabel),
                StaffKeyValue(
                  label: 'مدفوع',
                  value:
                      '${formatEgpAr(o.paid)} · باقي ${formatEgpAr(o.remaining)}',
                ),
                StaffKeyValue(
                  label: 'العقد',
                  value: d.contractSigned ? 'موقّع · ${d.contractDate}' : 'لسه',
                ),
                if (d.warrantyMonths != null)
                  StaffKeyValue(
                      label: 'الضمان', value: '${d.warrantyMonths} شهر'),
              ],
            ),
            StaffJourneyV2Card(
              level: d.level,
              placeReady: d.placeReady,
              budgetBand: d.budgetBand,
              needs: d.needs,
              priorities: d.priorities,
            ),
            if (d.fieldGroups.isNotEmpty) ...[
              const SizedBox(height: 8),
              StaffFieldGroupsCard(groups: d.fieldGroups),
            ],
            if (d.materials.isNotEmpty) ...[
              const SizedBox(height: 8),
              StaffKeyValueCard(
                title: 'الخامات اللي العميل اختارها',
                rows: [
                  for (final m in d.materials)
                    StaffKeyValue(
                      label: m.label,
                      value: [
                        if (m.note?.isNotEmpty ?? false) m.note!,
                        if (m.sampleRequested) 'عايز عينة',
                      ].join(' · '),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            EmployeeSpacePhotosSection(photos: d.photos),
            StaffRemotePhotoGrid(
              paths: [
                for (final p in d.photos)
                  if (p.kind != 'place') p.path
              ],
              captions: [
                for (final p in d.photos)
                  if (p.kind != 'place') p.caption
              ],
              crossAxisCount: 3,
              emptyLabel: 'مفيش صور من العميل على الطلب ده',
            ),
            if (d.notes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: StaffNote(text: 'ملاحظات · ${d.notes}'),
              ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'عرض سعر',
              icon: Icons.request_quote_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EmployeeQuoteBuilderScreen(orderId: orderId),
                ),
              ),
            ),
            const SizedBox(height: 8),
            StaffButton(
              label: 'تغيير حالة الطلب',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EmployeeStatusChangeScreen(
                    orderId: orderId,
                    currentStatus: o.status,
                  ),
                ),
              ),
            ),
            StaffButton(
              label: 'اللي العميل شايفه',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CustomerOrderViewScreen(orderId: orderId),
                ),
              ),
            ),
            const SizedBox(height: 8),
            StaffButton(
              label: 'ردود العميل على المراجعة',
              kind: StaffButtonKind.secondary,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StaffReviewRepliesScreen(orderId: orderId),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (!_noRejectStatuses.contains(o.status)) ...[
              const SizedBox(height: 8),
              StaffButton(
                label: 'رجّع للمراجعة بسبب',
                kind: StaffButtonKind.secondary,
                onPressed: () => _rejectRequest(context, ref, orderId),
              ),
            ],
            const SizedBox(height: 8),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'العقد',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          EmployeeContractScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'المدفوعات',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          EmployeePaymentsScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'مراحل التصنيع',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          EmployeeStagesScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StaffButton(
                  label: 'التسليم',
                  kind: StaffButtonKind.secondary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          EmployeeDeliveryScreen(orderId: orderId),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 8),
          ];
      },
    );
  }

}

/// حالات ميترجعش منها الطلب — متعاقد عليه أو بعدها أو منتهي.
const _noRejectStatuses = {
  'contracted',
  'in_production',
  'ready_for_delivery',
  'delivered',
  'closed',
  'cancelled',
  'rejected',
};

/// «رجّع للمراجعة بسبب»: دايلوج بيسأل السبب (٥ حروف على الأقل) وبينادي
/// reject_request — الطلب بيرجع للعميل مش بيتلغى.
Future<void> _rejectRequest(
  BuildContext context,
  WidgetRef ref,
  String orderId,
) async {
  final c = TextEditingController();
  final reason = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('سبب الرجوع'),
      content: TextField(
        controller: c,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'اكتب للعميل إيه اللي محتاج تعديل',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('إلغاء'),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: c,
          builder: (_, v, __) => FilledButton(
            onPressed: v.text.trim().length < 5
                ? null
                : () => Navigator.pop(ctx, v.text.trim()),
            child: const Text('ابعت'),
          ),
        ),
      ],
    ),
  );
  if (reason == null || !context.mounted) return;
  try {
    await rejectEmployeeRequest(orderId, reason);
    ref.invalidate(employeeOrdersProvider);
    ref.invalidate(employeeOrderDetailProvider(orderId));
    if (context.mounted) staffToastOk(context, 'الطلب رجع للعميل');
  } catch (e) {
    if (context.mounted) staffToastError(context, e);
  }
}

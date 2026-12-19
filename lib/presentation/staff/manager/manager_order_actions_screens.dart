import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../staff_async.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'manager_repository.dart';
import '../staff_labels.dart';


/// M-18 دليل حالات الطلب — قراءة فقط
class ManagerStatusGuideScreen extends StatelessWidget {
  const ManagerStatusGuideScreen({super.key});

  static const _rows = [
    ('submitted', 'العميل بعت الطلب', 'العميل'),
    ('in_review', 'الموظف بيراجع المقاسات', 'موظف'),
    ('quoted', 'العرض اتبعت للعميل', 'موظف'),
    ('awaiting_contract', 'مستني توقيع العقد', 'العميل'),
    ('contracted', 'العقد اتوقّع', 'موظف'),
    ('in_production', 'التنفيذ بدأ', 'الإنتاج'),
    ('ready_for_delivery', 'خلص ومستني التسليم', 'الإنتاج'),
    ('delivered', 'اتسلّم للعميل', 'الإنتاج'),
  ];

  @override
  Widget build(BuildContext context) {
    return StaffScaffold(
      appBar: StaffAppBar(
          title: 'دليل حالات الطلب',
          onClose: () => Navigator.of(context).maybePop()),
      body: StaffBody(children: [
        StaffTable(
          columns: const [
            StaffTableColumn(header: 'الحالة', flex: 2),
            StaffTableColumn(header: 'معناها', flex: 3),
            StaffTableColumn(header: 'مين', flex: 1),
          ],
          rows: [
            for (final r in _rows)
              [
                staffCellText(context, statusLabelAr(r.$1)),
                staffCellText(context, r.$2),
                staffCellText(context, r.$3),
              ],
          ],
        ),
        const SizedBox(height: 12),
        const StaffNote(
          text:
              'الحالة بتتغيّر من الطلب نفسه، وكل تغيير بيتسجل في سجل الإجراءات باسم الموظف والوقت. عدد الحالات الرسمية ١٤.',
        ),
      ]),
    );
  }

}

/// M-20 عرض سعر · التفاصيل (للعرض الحالي للطلب)
class ManagerQuoteDetailScreen extends ConsumerWidget {
  const ManagerQuoteDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(managerOrderProvider(orderId));
    final m0 = d.valueOrNull ?? const {};
    final o0 = m0['order'] as Map? ?? const {};
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'عرض سعر',
      subtitle: '${m0['customer_name'] ?? ''} · ${o0['order_number']}',
      loadingRows: 4,
      children: (m) {
        final v = m['version'] as Map?;
        if (v == null || v.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش عرض سعر للطلب ده')];
        }
        final total = (m['quote_total'] as num?)?.toDouble() ??
            ((v['total'] as num?)?.toDouble() ?? 0);
        // المقدم المسجّل على نسخة العرض؛ لو مش مسجّل يبان «—» مش رقم مخترع.
        final deposit =
            (v['deposit_egp'] as num?)?.toDouble();
        return [
            StaffKeyValueCard(
              title: 'الإجماليات',
              rows: [
                StaffKeyValue(label: 'الإجمالي', value: formatEgpAr(total)),
                StaffKeyValue(
                    label: 'العربون',
                    value: deposit == null
                        ? '—'
                        : '${formatEgpAr(deposit)}${v['deposit_percent'] != null ? ' · ٪${v['deposit_percent']}' : ''}'),
                StaffKeyValue(
                    label: 'المتبقي',
                    value: deposit == null ? '—' : formatEgpAr(total - deposit)),
                StaffKeyValue(
                    label: 'صالح حتى',
                    value: v['valid_until']?.toString() ?? '—'),
                StaffKeyValue(
                    label: 'الحالة',
                    value: statusLabelAr(v['status']?.toString())),
              ],
            ),
            const SizedBox(height: 12),
            ManagerItemsTable(versionId: v['id'].toString()),
        ];
      },
    );
  }

}

/// Quote line items table + materials summary (shared by M-15/M-20/M-23).
class ManagerItemsTable extends ConsumerWidget {
  const ManagerItemsTable({super.key, required this.versionId});
  final String versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(quoteItemsProvider(versionId));
    return StaffAsyncBody<List<Map<String, dynamic>>>(
      value: items,
      onRetry: () => ref.invalidate(quoteItemsProvider(versionId)),
      children: (list) {
        if (list.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش بنود')];
        }
        final total = list.fold<double>(
            0, (s, i) => s + ((i['line_total'] as num?)?.toDouble() ?? 0));
        return [
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'البند', flex: 3),
              StaffTableColumn(header: 'الكمية', flex: 1),
              StaffTableColumn(header: 'السعر', flex: 2),
              StaffTableColumn(header: 'الحالة', flex: 2),
            ],
            rows: [
              for (final i in list)
                [
                  staffCellName(context, i['title']?.toString() ?? ''),
                  staffCellText(context, '${i['qty'] ?? ''}'),
                  staffCellAmount(context, formatEgpAr(
                      (i['unit_price'] as num?)?.toDouble())),
                  staffCellText(context, _itemAvailLabel(
                      i['availability_status']?.toString())),
                ],
            ],
          ),
          const SizedBox(height: 12),
          StaffKeyValueCard(
            title: 'الملخص',
            rows: [
              StaffKeyValue(label: 'تكلفة المواد', value: formatEgpAr(total)),
            ],
          ),
        ];
      },
    );
  }
}
String _itemAvailLabel(String? s) => switch (s) {
      'available_in_catalog' || 'available_in_stock' => 'متوفر',
      'available_from_supplier' => 'من المورد',
      'pending_verification' => 'تحت التحقق',
      'unavailable' => 'ناقص',
      'discontinued' => 'متوقف',
      'alternative_suggested' => 'بديل مقترح',
      _ => '—',
    };
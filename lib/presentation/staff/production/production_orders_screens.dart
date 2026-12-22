import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import 'production_repository.dart';
import 'production_stages_screen.dart';
import '../../../core/num_parse.dart';

// ---------------------------------------------------------------------------
// P-01 أوامر التصنيع
// ---------------------------------------------------------------------------

class ProductionOrdersScreen extends ConsumerStatefulWidget {
  const ProductionOrdersScreen({super.key});

  @override
  ConsumerState<ProductionOrdersScreen> createState() =>
      _ProductionOrdersScreenState();
}

class _ProductionOrdersScreenState
    extends ConsumerState<ProductionOrdersScreen> {
  int _chip = 0;
  // المراحل الخمسة كلها موجودة + «مستني البدء» للطلب المتعاقد عليه قبل أول مرحلة.
  static const _chips = [
    'الكل', 'مستني البدء', 'قيد التصنيع', 'التشطيب', 'التسليم', 'متأخر',
  ];
  static const _lateChip = 5;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(productionOrdersProvider);
    return StaffAsyncScaffold<List<ProductionOrder>>(
      value: orders,
      title: 'أوامر التصنيع',
      loadingRows: 6,
      onRetry: () => ref.invalidate(productionOrdersProvider),
      subtitleOf: (all) =>
          '${formatCountAr(all.length)} شغالة · ${formatCountAr(all.where((o) => o.isLate).length)} متأخرين',
      children: (all) {
        var list = all;
        if (_chip == _lateChip) {
          list = list.where((o) => o.isLate).toList();
        } else if (_chip > 0) {
          list = list.where((o) => o.stageName == _chips[_chip]).toList();
        }
        final late = all.where((o) => o.isLate).length;
        return [
          StaffFilterChips(
              options: _chips,
              selectedIndex: _chip,
              onSelect: (i) => setState(() => _chip = i),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('${formatCountAr(list.length)} أوامر شغالة', true),
              if (late > 0) ('${formatCountAr(late)} متأخرين', true),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الأمر', flex: 2),
                StaffTableColumn(header: 'الطلب', flex: 3),
                StaffTableColumn(header: 'المرحلة', flex: 2),
                StaffTableColumn(header: 'التسليم', flex: 2),
              ],
              rows: [
                for (final o in list)
                  [
                    staffCellCode(context, o.orderNumber),
                    staffCellName(context, 
                        '${o.categoryName} · ${o.customerName}'),
                    StaffStatusChip(
                      label: o.isLate
                          ? 'متأخر ${formatCountAr(o.daysLate)} يوم'
                          : '${o.stageName} · ${formatCountAr(o.stageDone)} من ${formatCountAr(o.stageTotal)}',
                      tone: o.isLate
                          ? StaffChipTone.red
                          : StaffChipTone.blue,
                    ),
                    staffCellText(context, formatDateArOr(o.deliveryDate)),
                  ],
              ],
              onRowTap: (i) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ProductionOrderScreen(orderId: list[i].id),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const StaffNote(
              text:
                  'الأوامر اللي فات ميعادها بتيجي فوق لوحدها · ميعاد التسليم اللي في العقد مش بيتغير، لو حصل تأخير سجّله من جوه الأمر.',
            ),
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// P-02 الطلب
// ---------------------------------------------------------------------------

class ProductionOrderScreen extends ConsumerWidget {
  const ProductionOrderScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(productionOrderProvider(orderId));
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: d,
      title: 'الأمر',
      loadingRows: 4,
      onRetry: () => ref.invalidate(productionOrderProvider(orderId)),
      onClose: staffClose(context),
      titleOf: (m) => (m['order'] as Map?)?['order_number']?.toString() ?? '',
      subtitleOf: (m) =>
          '${m['customer_name'] ?? ''} · ${m['category_name'] ?? ''}',
      children: (m) {
        final o = (m['order'] as Map?) ?? const {};
        final c = m['contract'] as Map?;
        final items = m['items'] as List? ?? const [];
        final drawings = m['drawings'] as List? ?? const [];
        return [
          StaffKeyValueCard(
              title: 'الطلب',
              rows: [
                StaffKeyValue(
                    label: 'العميل',
                    value:
                        '${m['customer_name'] ?? ''} · ${m['phone'] ?? ''}'),
                StaffKeyValue(
                    label: 'النوع',
                    value:
                        '${m['category_name'] ?? ''} · ${o['status'] ?? ''}'),
                StaffKeyValue(
                    label: 'المقاس',
                    value: _sizeText(o)),
                StaffKeyValue(
                    label: 'التسليم في العقد',
                    value: formatDateArOr(c?['delivery_date']?.toString())),
              ],
            ),
            const SizedBox(height: 12),
            if (items.isNotEmpty)
              StaffCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('الخامات والبنود', style: StaffText.of(context).cardTitle),
                    const SizedBox(height: 8),
                    for (final i in items.take(6))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${(i as Map)['title']} · ${(i['qty'] ?? '')} ${(i['unit'] ?? '')}',
                          style: StaffText.of(context).cardBody,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الرسومات', style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 8),
                  Text('${drawings.length} صور ورسومات من العميل',
                      style: StaffText.of(context).cardKey),
                ],
              ),
            ),
            const SizedBox(height: 16),
            StaffButton(
              label: 'المراحل',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProductionStagesScreen(orderId: orderId),
                ),
              ),
            ),
        ];
      },
    );
  }

  static String _sizeText(Map o) {
    if (o['size_mode'] == 'exact') {
      final size = sizeAr(
          numOrNull(o['width_cm']), numOrNull(o['depth_cm']), numOrNull(o['height_cm']));
      return size.isEmpty ? '—' : '$size سم';
    }
    return o['area_text']?.toString() ?? '—';
  }

}


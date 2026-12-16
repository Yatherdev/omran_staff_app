import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'manager_followup_repository.dart';

// ---------------------------------------------------------------------------
// M-34 الإنتاج
// ---------------------------------------------------------------------------

class ManagerProductionScreen extends ConsumerStatefulWidget {
  const ManagerProductionScreen({super.key});
  @override
  ConsumerState<ManagerProductionScreen> createState() =>
      _ManagerProductionScreenState();
}

class _ManagerProductionScreenState
    extends ConsumerState<ManagerProductionScreen> {
  String _search = '';
  String _stage = 'الكل';
  static const _stages = [
    'الكل', 'في الورشة', 'قيد التصنيع', 'التشطيب', 'التجميع', 'التسليم'
  ];

  @override
  Widget build(BuildContext context) {
    final prod = ref.watch(managerProductionProvider);
    final all = prod.valueOrNull ?? const <Map<String, dynamic>>[];
    var list = all;
    if (_search.isNotEmpty) {
      list = list
          .where((o) =>
              (o['order_number']?.toString() ?? '').contains(_search))
          .toList();
    }
    if (_stage != 'الكل') {
      list = list
          .where((o) => o['stage_name']?.toString() == _stage)
          .toList();
    }
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: prod,
      title: 'الإنتاج',
      subtitle: 'أوامر مفتوحة',
      loadingRows: 6,
      onRetry: () => ref.invalidate(managerProductionProvider),
      children: (_) => [
            StaffFilterBar(
              hint: 'ابحث برقم الأمر',
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 8),
            StaffFilterChips(
              options: _stages,
              selectedIndex: _stages.indexOf(_stage),
              onSelect: (i) => setState(() => _stage = _stages[i]),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('${list.length} أوامر', true),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الأمر', flex: 2),
                StaffTableColumn(header: 'المشروع', flex: 3),
                StaffTableColumn(header: 'المرحلة', flex: 2),
              ],
              rows: [
                for (final o in list)
                  [
                    staffCellCode(context, o['order_number']?.toString() ?? '—'),
                    staffCellName(context, 
                        '${o['category_name'] ?? ''} · ${o['customer_name'] ?? ''}',
                        secondary: 'تسليم ${o['delivery_date'] ?? '—'}'),
                    staffCellText(context, o['stage_name']?.toString() ?? '—'),
                  ],
              ],
            ),
      ],
    );
  }

  static void _noop() {}
}


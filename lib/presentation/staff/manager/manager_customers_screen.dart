import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'manager_more_repository.dart';

// M-49 العملاء
// ---------------------------------------------------------------------------

class ManagerCustomersScreen extends ConsumerStatefulWidget {
  const ManagerCustomersScreen({super.key});
  @override
  ConsumerState<ManagerCustomersScreen> createState() =>
      _ManagerCustomersScreenState();
}

class _ManagerCustomersScreenState
    extends ConsumerState<ManagerCustomersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(managerCustomersProvider);
    final all = customers.valueOrNull ?? const <Map<String, dynamic>>[];
    var list = all;
    if (_search.isNotEmpty) {
      list = list
          .where((c) =>
              (c['full_name']?.toString() ?? '').contains(_search) ||
              (c['phone']?.toString() ?? '').contains(_search))
          .toList();
    }
    final active = list.where((c) => (c['orders'] as int) > 0).length;
    final avg = list.isEmpty
        ? 0.0
        : list.fold<int>(0, (s, c) => s + (c['orders'] as int)) /
            list.length;
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: customers,
      title: 'العملاء',
      subtitle: 'كل العملاء',
      loadingRows: 6,
      onRetry: () => ref.invalidate(managerCustomersProvider),
      children: (_) => [
            StaffFilterBar(
              hint: 'ابحث باسم العميل أو الموبايل',
              onChanged: (v) => setState(() => _search = v),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('$active نشط', true),
              ('متوسط ${formatNumberAr(avg, decimals: 1)} طلب', false),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'العميل', flex: 3),
                StaffTableColumn(header: 'الطلبات', flex: 1),
                StaffTableColumn(header: 'الحالة', flex: 2),
              ],
              rows: [
                for (final c in list)
                  [
                    staffCellName(context, 
                        c['full_name']?.toString() ?? '—',
                        secondary: c['phone']?.toString()),
                    staffCellText(context, '${c['orders']}'),
                    staffCellText(context, 
                        (c['orders'] as int) > 0 ? 'نشط' : 'جديد'),
                  ],
              ],
            ),
      ],
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------

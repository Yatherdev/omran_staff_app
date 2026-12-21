// P-11 (بديل): مهام الورشة الحقيقية من staff_list_tasks.
//
// قبل كده تاب «المهام» عند الإنتاج كان بيعرض الإشعارات، فالمهام اللي
// بتتولد من المحادثات والتحقق مكانش ليها أي شاشة عند النجار.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../employee/employee_repository.dart';
import '../staff_async.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import 'production_orders_screens.dart';

class ProductionTasksScreen extends ConsumerWidget {
  const ProductionTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(employeeTasksProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: tasks,
      title: 'المهام',
      loadingRows: 5,
      onRetry: () => ref.invalidate(employeeTasksProvider),
      subtitleOf: (list) => list.isEmpty
          ? 'مفيش مهام مفتوحة'
          : '${formatCountAr(list.length)} مهمة مفتوحة',
      children: (list) {
        if (list.isEmpty) {
          return const [StaffEmptyState(title: 'مفيش مهام مفتوحة')];
        }
        final high = list.where((t) => t['priority'] == 'high').length;
        return [
          StaffCountRow(span: staffCountSpan(context, [
            ('${formatCountAr(list.length)} مهمة', true),
            if (high > 0) ('${formatCountAr(high)} مستعجلة', true),
          ])),
          for (final t in list)
            InkWell(
              onTap: t['request_id'] == null
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProductionOrderScreen(
                              orderId: t['request_id'].toString()),
                        ),
                      ),
              child: StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t['title']?.toString() ?? '—',
                          style: StaffText.of(context).cardTitle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StaffStatusChip(
                        label: _priorityAr(t['priority']?.toString()),
                        tone: t['priority'] == 'high'
                            ? StaffChipTone.red
                            : StaffChipTone.blue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (t['order_number'] != null)
                        'طلب ${t['order_number']}',
                      if (t['due_at'] != null)
                        'مستحقة ${formatDateAr('${t['due_at']}')}',
                    ].join(' · '),
                    style: StaffText.of(context).cardKey,
                  ),
                ],
              ),
            ),
            ),
        ];
      },
    );
  }
}

String _priorityAr(String? p) => switch (p) {
      'high' => 'مستعجلة',
      'low' => 'عادية',
      _ => 'عادية',
    };

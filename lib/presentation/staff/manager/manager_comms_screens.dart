import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme.dart';
import '../employee/employee_comm_screens.dart' show EmployeeChatScreen;
import '../employee/employee_repository.dart'
    show employeeComplaintsProvider;
import '../staff_async.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'manager_followup_repository.dart';

// ---------------------------------------------------------------------------
// M-41 المحادثات
// ---------------------------------------------------------------------------

class ManagerConversationsScreen extends ConsumerWidget {
  const ManagerConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(managerConversationsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: convs,
      title: 'المحادثات',
      subtitle: 'كل المحادثات',
      loadingRows: 5,
      onRetry: () => ref.invalidate(managerConversationsProvider),
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.length} محادثة', true),
          ])),
          if (list.isEmpty)
            const StaffEmptyState(title: 'مفيش محادثات')
          else
            for (final c in list)
              StaffCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${c['customer_name'] ?? ''} · ${c['order_number'] ?? 'محادثة عامة'}',
                    style: StaffText.of(context).tableName,
                  ),
                  subtitle: Text(
                    c['status']?.toString() ?? '',
                    style: StaffText.of(context).cardKey,
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: c['request_id'] == null
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => EmployeeChatScreen(
                                orderId: c['request_id'].toString()),
                          )),
                ),
              ),
          const SizedBox(height: 12),
          const StaffNote(
            text:
                'المحادثات بتتفتح في تطبيق العمليات، والرد بيتكتب هناك عشان يفضل في نفس الخيط مع العميل.',
          ),
      ],
    );
  }

  static void _noop() {}
}

// ---------------------------------------------------------------------------
// M-42/43 الشكاوى
// ---------------------------------------------------------------------------

class ManagerComplaintsScreen extends ConsumerWidget {
  const ManagerComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final complaints = ref.watch(employeeComplaintsProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: complaints,
      title: 'الشكاوى',
      subtitle: 'كل الشكاوى',
      loadingRows: 4,
      children: (list) => [
          StaffCountRow(span: staffCountSpan(context, [
            ('${list.where((c) => c['status'] == 'open').length} مفتوحة', true),
          ])),
          StaffTable(
            columns: const [
              StaffTableColumn(header: 'التذكرة', flex: 1),
              StaffTableColumn(header: 'الموضوع', flex: 3),
              StaffTableColumn(header: 'الحالة', flex: 2),
            ],
            rows: [
              for (final c in list)
                [
                  staffCellCode(context, c['order_number']?.toString() ?? '—'),
                  staffCellText(context, 
                      '${c['kind'] ?? ''} · ${c['description'] ?? ''}'),
                  staffCellText(context, c['status']?.toString() ?? '—'),
                ],
            ],
          ),
      ],
    );
  }

  static void _noop() {}
}


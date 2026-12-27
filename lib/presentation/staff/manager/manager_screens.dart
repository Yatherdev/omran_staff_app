import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_labels.dart';
import '../staff_progressive.dart';
import '../staff_scaffold.dart';
import '../staff_toast.dart';
import 'manager_order_screens.dart';
import 'manager_followup_repository.dart';
import 'manager_repository.dart';
import '../employee/employee_repository.dart';
import '../../../core/app_clock.dart';
import '../../../core/num_parse.dart';

/// M-09 لوحة المدير — KPI strip + open orders, aggregates only.
class ManagerDashboardScreen extends ConsumerWidget {
  const ManagerDashboardScreen({super.key, this.today});

  /// تاريخ ثابت بدل «النهارده»: الصور المرجعية والتستات بتتنده بيه عشان
  /// الشاشة تطلع زي ما هي كل يوم. null = تاريخ الجهاز زي العادي.
  final DateTime? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(managerDashboardProvider);
    final d0 = dash.valueOrNull ?? const {};
    final revenue = numOrNull(d0['monthRevenue']) ?? 0;
    final collected = numOrNull(d0['monthCollected']) ?? 0;
    final openCount = intOr(d0['openCount']);
    final recent = d0['recent'] as List? ?? const [];
    // معاينات النهاردة: الحجوزات المؤكدة اللي ميعادها النهاردة بس.
    final bookings = ref.watch(managerBookingsProvider);
    final todayInspections =
        _todayInspections(bookings.valueOrNull ?? const [], today ?? appNow());
    return StaffAsyncScaffold<Map<String, dynamic>>(
      value: dash,
      title: 'لوحة المدير',
      subtitle: _todayLabel(today ?? appNow()),
      loadingRows: 6,
      onRetry: () => ref.invalidate(managerDashboardProvider),
      children: (d) => [
        StaffKpiStrip(items: [
              StaffKpi(
                label: 'إيراد الشهر',
                value: formatEgpAr(revenue),
                detail: 'من عروض السعر الحالية',
              ),
              StaffKpi(
                label: 'المحصّل',
                value: formatEgpAr(collected),
                detail: revenue > 0
                    ? formatPercentAr(collected / revenue * 100)
                    : '—',
                detailTone: StaffKpiTone.up,
              ),
              StaffKpi(
                label: 'الطلبات المفتوحة',
                value: formatNumberAr(openCount),
              ),
              StaffKpi(
                label: 'المتبقي',
                value: formatEgpAr(revenue - collected),
                detail: 'إيراد − محصّل',
              ),
            ]),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'الطلبات المفتوحة'),
            if (recent.isEmpty)
              const StaffEmptyState(title: 'مفيش طلبات')
            else
              StaffTable(
                cardsOnCompact: true,
                columns: const [
                  StaffTableColumn(header: 'الطلب', flex: 2),
                  StaffTableColumn(header: 'العميل', flex: 3),
                  StaffTableColumn(header: 'الحالة', flex: 2),
                  StaffTableColumn(header: 'الإجمالي', flex: 2),
                ],
                rows: [
                  for (final r in recent.take(6))
                    [
                      staffCellCode(context, r['order_number']?.toString() ?? '',
                          wrap: true),
                      staffCellName(context,
                          r['customer_name']?.toString() ?? '—',
                          wrap: true),
                      staffCellText(context, statusLabelAr(r['status']),
                          wrap: true),
                      staffCellAmount(
                          context, staffMoneyAr(numOrNull(r['total_egp'])),
                          wrap: true),
                    ],
                ],
              ),
            const SizedBox(height: 16),
            const StaffSectionHeader(title: 'معاينات النهاردة'),
            if (todayInspections.isEmpty)
              const StaffEmptyState(title: 'مفيش معاينات مؤكدة النهاردة')
            else
              StaffTable(
                cardsOnCompact: true,
                columns: const [
                  StaffTableColumn(header: 'الوقت', flex: 2),
                  StaffTableColumn(header: 'العميل', flex: 3),
                  StaffTableColumn(header: 'العنوان', flex: 4),
                ],
                rows: [
                  for (final b in todayInspections)
                    [
                      staffCellText(
                          context,
                          formatTimeAr(b['scheduled_at']?.toString() ?? ''),
                          wrap: true),
                      staffCellName(context,
                          b['customer_name']?.toString() ?? '—',
                          wrap: true),
                      staffCellText(context,
                          (b['address_ar']?.toString() ?? '').trim().isEmpty
                              ? 'مفيش عنوان مسجل'
                              : b['address_ar'].toString(),
                          wrap: true),
                    ],
                ],
              ),
      ],
    );
  }

  /// حجوزات المعاينة المؤكدة اللي ميعادها نفس اليوم — الأقرب في الأول.
  static List<Map<String, dynamic>> _todayInspections(
    List<Map<String, dynamic>> all,
    DateTime now,
  ) {
    final rows = [
      for (final b in all)
        if ('${b['kind']}' == 'inspection' &&
            '${b['status']}' == 'confirmed' &&
            _sameDay(
                DateTime.tryParse('${b['scheduled_at'] ?? ''}')?.toLocal(), now))
          b,
    ];
    rows.sort((a, b) =>
        '${a['scheduled_at'] ?? ''}'.compareTo('${b['scheduled_at'] ?? ''}'));
    return rows;
  }

  static bool _sameDay(DateTime? at, DateTime now) =>
      at != null && at.year == now.year && at.month == now.month && at.day == now.day;

  static String _todayLabel(DateTime now) {
    const days = [
      'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس',
      'الجمعة', 'السبت', 'الأحد'
    ];
    return '${days[now.weekday - 1]} ${now.day}/${now.month}';
  }

}

// ---------------------------------------------------------------------------
// M-10 صندوق المهام
// ---------------------------------------------------------------------------

class ManagerTasksScreen extends ConsumerStatefulWidget {
  const ManagerTasksScreen({super.key});

  @override
  ConsumerState<ManagerTasksScreen> createState() =>
      _ManagerTasksScreenState();
}

class _ManagerTasksScreenState extends ConsumerState<ManagerTasksScreen> {
  String _search = '';
  String _kind = 'الكل';

  static const _kinds = ['الكل', 'دفعات', 'عقود', 'شكاوى', 'رسائل', 'تسعير', 'تسليم'];

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(managerTasksProvider);
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: tasks,
      title: 'صندوق المهام',
      subtitle: 'الكل مفتوح',
      loadingRows: 6,
      onRetry: () => ref.invalidate(managerTasksProvider),
      children: (all) {
        var list = all;
        if (_kind != 'الكل') {
          list = list
              .where((t) =>
                  (t['title']?.toString() ?? '')
                      .contains(_kind) ||
                  (t['kind']?.toString() ?? '') == _kind)
              .toList();
        }
        if (_search.isNotEmpty) {
          list = list
              .where((t) =>
                  (t['title']?.toString() ?? '')
                      .contains(_search) ||
                  (t['order_number']?.toString() ?? '')
                      .contains(_search))
              .toList();
        }
        final late = list.where((t) {
          final due = DateTime.tryParse(t['due_at']?.toString() ?? '');
          return due != null &&
              due.isBefore(DateTime.now()) &&
              t['status'] == 'open';
        }).length;
          return [
            StaffFilterBar(
              hint: 'ابحث في المهام',
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 8),
            StaffFilterChips(
              options: _kinds,
              selectedIndex: _kinds.indexOf(_kind),
              onSelect: (i) => setState(() => _kind = _kinds[i]),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('${list.length} مهمة', true),
              ('$late متأخرة', late > 0),
            ])),
            if (list.isEmpty)
              const StaffEmptyState(title: 'مفيش مهام')
            else
              for (final t in list)
                _TaskTile(task: t, onClose: () async {
                  await staffCloseTask('${t['id']}');
                  ref.invalidate(managerTasksProvider);
                }),
          ];
      },
    );
  }

}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task, required this.onClose});
  final Map<String, dynamic> task;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final due = DateTime.tryParse(task['due_at']?.toString() ?? '');
    final late = due != null &&
        due.isBefore(DateTime.now()) &&
        task['status'] == 'open';
    return StaffCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(task['title']?.toString() ?? '',
            style: StaffText.of(context).tableName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task['order_number'] != null)
              StaffLtrText(task['order_number'].toString(),
                  style: StaffText.of(context).tableCode),
            Text(
              task['priority'] == 'high' ? 'عالية' : 'عادية',
              style: StaffText.of(context).cardKey,
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StaffStatusChip(
              label: late ? 'متأخرة' : _slaLabel(due),
              tone: late ? StaffChipTone.red : StaffChipTone.amber,
            ),
            IconButton(
              icon: const Icon(Icons.check_circle_outline, size: 20),
              onPressed: onClose,
              tooltip: 'اقفل المهمة',
            ),
          ],
        ),
      ),
    );
  }

  static String _slaLabel(DateTime? due) {
    if (due == null) return '—';
    final diff = due.difference(DateTime.now());
    if (diff.isNegative) return 'متأخرة';
    if (diff.inHours < 24) return 'بعد ${diff.inHours} س';
    return 'بعد ${diff.inDays} ي';
  }
}

// ---------------------------------------------------------------------------
// M-11 تفاصيل المهمة
// ---------------------------------------------------------------------------

class ManagerTaskDetailScreen extends ConsumerWidget {
  const ManagerTaskDetailScreen({super.key, required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(managerTasksProvider);
    final list = tasks.valueOrNull ?? const <Map<String, dynamic>>[];
    final t = list.firstWhere((x) => x['id'] == taskId,
        orElse: () => <String, dynamic>{});
    return StaffAsyncScaffold<List<Map<String, dynamic>>>(
      value: tasks,
      title: 'تفاصيل المهمة',
      subtitle: t['order_number']?.toString() ?? '',
      loadingRows: 3,
      children: (_) {
        if (t.isEmpty) {
          return const [StaffEmptyState(title: 'المهمة مش موجودة')];
        }
        return [
            StaffCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaffLtrText(t['order_number']?.toString() ?? '—',
                      style: StaffText.of(context).tableCode),
                  const SizedBox(height: 8),
                  Text(t['title']?.toString() ?? '',
                      style: StaffText.of(context).cardTitle),
                  const SizedBox(height: 4),
                  Text(
                    'الأولوية: ${t['priority'] == 'high' ? 'عالية' : 'عادية'}',
                    style: StaffText.of(context).cardKey,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            StaffButtonRow(children: [
              Expanded(
                child: StaffButton(
                  label: 'اقفل المهمة',
                  kind: StaffButtonKind.secondary,
                  onPressed: () async {
                    try {
                      await staffCloseTask(taskId);
                      ref.invalidate(managerTasksProvider);
                      if (context.mounted) Navigator.of(context).maybePop();
                    } catch (e) {
                      if (context.mounted) staffToastError(context, e);
                    }
                  },
                ),
              ),
            ]),
        ];
      },
    );
  }

}

// ---------------------------------------------------------------------------
// M-12 الطلبات
// ---------------------------------------------------------------------------

class ManagerOrdersScreen extends ConsumerStatefulWidget {
  const ManagerOrdersScreen({super.key});

  @override
  ConsumerState<ManagerOrdersScreen> createState() =>
      _ManagerOrdersScreenState();
}

class _ManagerOrdersScreenState extends ConsumerState<ManagerOrdersScreen> {
  int _chip = 0;
  String _search = '';
  static const _chips = ['الكل', 'متأخر', 'النهاردة', 'عروض سعر'];

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(managerOrdersProvider);
    final all = orders.valueOrNull ?? const <EmployeeOrder>[];
    var list = all;
    if (_search.isNotEmpty) {
      list = list
          .where((o) =>
              o.orderNumber.contains(_search) ||
              o.customerName.contains(_search))
          .toList();
    }
    if (_chip == 1) list = list.where((o) => o.isLate).toList();
    if (_chip == 2) {
      final today = DateTime.now();
      list = list
          .where((o) =>
              o.createdAt.year == today.year &&
              o.createdAt.month == today.month &&
              o.createdAt.day == today.day)
          .toList();
    }
    if (_chip == 3) {
      list = list.where((o) => o.status == 'quoted').toList();
    }
    final open = all
        .where((o) =>
            !const {'delivered', 'closed', 'cancelled', 'rejected'}.contains(o.status))
        .length;
    final quoted = all.where((o) => o.status == 'quoted').length;
    return StaffAsyncScaffold<List<EmployeeOrder>>(
      value: orders,
      title: 'الطلبات',
      subtitle: 'كل الطلبات',
      loadingRows: 6,
      onRetry: () {
        ref.read(managerOrdersPageProvider.notifier).state = 1;
        ref.invalidate(managerOrdersProvider);
      },
      children: (_) => [
            StaffFilterBar(
              hint: 'ابحث برقم الطلب أو اسم العميل',
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 8),
            StaffFilterChips(
              options: [
                for (var i = 0; i < _chips.length; i++)
                  i == 1
                      ? 'متأخر ${all.where((o) => o.isLate).length}'
                      : _chips[i],
              ],
              selectedIndex: _chip,
              onSelect: (i) => setState(() => _chip = i),
            ),
            StaffCountRow(span: staffCountSpan(context, [
              ('$open مفتوح', true),
              ('$quoted معروض', false),
            ])),
            StaffTable(
              columns: const [
                StaffTableColumn(header: 'الطلب', flex: 2),
                StaffTableColumn(header: 'العميل', flex: 3),
                StaffTableColumn(header: 'الحالة', flex: 2),
                StaffTableColumn(header: 'الإجمالي', flex: 2),
              ],
              rows: [
                for (final o in list)
                  [
                    staffCellCode(context, o.orderNumber),
                    staffCellName(context, o.customerName,
                        secondary: o.categoryName),
                    staffCellText(context, statusLabelAr(o.status)),
                    staffCellAmount(context, formatEgpAr(o.total)),
                  ],
              ],
              onRowTap: (i) => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ManagerOrderDetailScreen(orderId: list[i].id),
                ),
              ),
            ),
            if (ref.watch(managerOrdersHasMoreProvider) &&
                _search.isEmpty &&
                _chip == 0)
              StaffLoadMore(
                onVisible: () =>
                    ref.read(managerOrdersPageProvider.notifier).state++,
              ),
      ],
    );
  }

}

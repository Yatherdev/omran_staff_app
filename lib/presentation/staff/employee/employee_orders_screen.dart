import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../theme/colors.dart';
import '../../theme/staff_type.dart';
import '../staff_async.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_scaffold.dart';
import 'employee_order_screens.dart';
import 'employee_repository.dart';

/// E-01 / E-02 / E-27..E-30: الطلبات — one screen, chip filters and
/// the four global states. «المنتهى» is the same list restricted to
/// orders already touched (staff_first_action_at != null).
class EmployeeOrdersScreen extends ConsumerStatefulWidget {
  const EmployeeOrdersScreen({super.key});

  @override
  ConsumerState<EmployeeOrdersScreen> createState() =>
      _EmployeeOrdersScreenState();
}

class _EmployeeOrdersScreenState extends ConsumerState<EmployeeOrdersScreen> {
  int _chip = 0; // 0 all, 1 new, 2 quoted, 3 in-progress, 4 ready, 5 late, 6 done
  bool _showDone = false;

  static const _chips = [
    'الكل', 'جديد', 'عرض سعر', 'متفق عليه', 'في التصنيع', 'جاهز للتسليم',
    'متأخر', 'متسلم', 'المنتهى',
  ];

  List<EmployeeOrder> _filter(List<EmployeeOrder> all) {
    final touched = _showDone;
    var list = all.where((o) =>
        touched ? o.staffFirstActionAt != null : o.staffFirstActionAt == null).toList();
    if (_chip == 7) list = list.where((o) => o.status == 'delivered').toList();
    if (_chip == 6) list = list.where((o) => o.isLate).toList();
    if (_chip == 1) list = list.where((o) => o.status == 'new').toList();
    if (_chip == 2) list = list.where((o) => o.status == 'quoted').toList();
    if (_chip == 5) list = list.where((o) => o.status == 'ready').toList();
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(employeeOrdersProvider);
    return StaffAsyncScaffold<List<EmployeeOrder>>(
      value: async,
      title: 'الطلبات',
      loadingRows: 6,
      errorMessage: 'حصل خطأ في تحميل الطلبات',
      onRetry: () => ref.invalidate(employeeOrdersProvider),
      subtitleOf: (orders) {
        final open = orders.where((o) => o.staffFirstActionAt == null).length;
        final late = orders.where((o) => o.isLate).length;
        return _showDone
            ? 'المنتهى'
            : late > 0
                ? '$open مفتوحة · $late متأخرين'
                : '$open مفتوحة';
      },
      children: (orders) {
        final list = _filter(orders);
        return [
          StaffFilterChips(
              options: _chips,
              selectedIndex: _chip,
              onSelect: (i) => setState(() {
                _chip = i;
                _showDone = i == 8;
              }),
            ),
            StaffCountRow(span: staffCountSpan([('الطلبات', true), (' · الأحدث الأول', false)])),
            if (list.isEmpty)
              const StaffEmptyState(title: 'مفيش طلبات هنا')
            else
              for (final o in list)
                EmployeeOrderCard(
                  order: o,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => o.untouched
                        ? EmployeeIntakeScreen(orderId: o.id)
                        : EmployeeOrderHubScreen(orderId: o.id),
                  )),
                ),
        ];
      },
    );
  }

  static void _noop() {}
}

class EmployeeOrderCard extends StatelessWidget {
  const EmployeeOrderCard({
    super.key,
    required this.order,
    this.actionLabel,
    this.onTap,
  });
  final String? actionLabel;
  final VoidCallback? onTap;
  final EmployeeOrder order;

  @override
  Widget build(BuildContext context) {
    return StaffCard(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StaffLtr(
                  child: Text(order.orderNumber,
                      style: StaffText.tableCode),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(order.customerName,
                      style: StaffText.tableName,
                      overflow: TextOverflow.ellipsis),
                ),
                StaffStatusChip(
                  label: order.isLate ? 'متأخر' : order.status,
                  tone: order.isLate
                      ? StaffChipTone.red
                      : order.status == 'delivered'
                          ? StaffChipTone.green
                          : StaffChipTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${order.categoryName} · ${order.areaText} · ${formatEgpAr(order.total)} ج.م',
              style: StaffText.cardBody,
            ),
            const SizedBox(height: 4),
            Text(
              'مدفوع ${formatEgpAr(order.paid)} · باقي ${formatEgpAr(order.remaining)}',
              style: StaffText.cardKey,
            ),
            if (order.isLate)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: StaffNote(
                  text: 'باقي متأخر ${formatNumberAr(order.daysLate)} يوم',
                  kind: StaffNoteKind.amber,
                ),
              ),
            if (actionLabel != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: StaffButton(
                  label: actionLabel!,
                  kind: StaffButtonKind.secondary,
                  onPressed: onTap,
                ),
              ),
          ],
        ),
      ),
    );
  }
}



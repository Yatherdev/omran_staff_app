// اتجاه ١ — شاشة الطابور: قايمة مرتبة بالأولوية مش بالتاريخ.
//
// الفجوة اللي بتحلها: «مفيش ترتيب أولوية، ومفيش الخطوة الجاية».
// كل صف بيقول: الطلب، العميل، ليه واقف هنا، وإيه اللي المفروض يتعمل.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_toast.dart';
import '../../presentation/staff/staff_scaffold.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';

class D1QueueScreen extends ConsumerStatefulWidget {
  const D1QueueScreen({super.key, this.onOpenOrder});

  /// لما المستخدم يدوس على طلب — الشاشة اللي بعدها (شاشة الطلب).
  final void Function(String orderId)? onOpenOrder;

  @override
  ConsumerState<D1QueueScreen> createState() => _D1QueueScreenState();
}

class _D1QueueScreenState extends ConsumerState<D1QueueScreen> {
  /// فلتر سريع: الكل / متأخر / مستني مني.
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(employeeOrdersProvider);
    return StaffScaffold(
      appBar: const StaffAppBar(title: 'الشغل', subtitle: 'مرتب بالأولوية'),
      body: orders.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrdersProvider),
        ),
        data: (list) => _body(list),
      ),
    );
  }

  Widget _body(List<EmployeeOrder> all) {
    final rows = [
      for (final o in all)
        (
          order: o,
          priority: d1PriorityOf(
            isLate: o.isLate,
            daysLate: o.daysLate,
            status: o.status,
            total: o.total,
            paid: o.paid,
            lastMessageAt: o.lastMessageAt,
            staffFirstActionAt: o.staffFirstActionAt,
          ),
        ),
    ]..sort((a, b) => a.priority.score.compareTo(b.priority.score));

    final filtered = switch (_filter) {
      1 => rows.where((r) => r.priority.score == 0).toList(),
      2 => rows.where((r) => r.priority.score <= 2).toList(),
      _ => rows,
    };

    final late = rows.where((r) => r.priority.score == 0).length;
    final mine = rows.where((r) => r.priority.score <= 2).length;

    if (all.isEmpty) {
      return const D1Empty(
        title: 'مفيش شغل دلوقتي',
        message: 'أول ما يوصل طلب جديد هيظهر هنا على طول.',
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              Row(
                children: [
                  D1Stat(
                    label: 'متأخر',
                    value: formatNumberAr(late),
                    tone: late > 0 ? D1StatTone.bad : D1StatTone.neutral,
                  ),
                  const SizedBox(width: 8),
                  D1Stat(
                    label: 'مستني مني',
                    value: formatNumberAr(mine),
                    tone: mine > 0 ? D1StatTone.good : D1StatTone.neutral,
                  ),
                  const SizedBox(width: 8),
                  D1Stat(label: 'الكل', value: formatNumberAr(all.length)),
                ],
              ),
              const SizedBox(height: D1.gap),
              Row(
                children: [
                  for (final f in ['الكل', 'متأخر', 'مستني مني'])
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: StaffChip(
                        label: f,
                        selected: _filter == ['الكل', 'متأخر', 'مستني مني'].indexOf(f),
                        onTap: () => setState(
                          () => _filter = ['الكل', 'متأخر', 'مستني مني'].indexOf(f),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: D1.gap),
              for (final r in filtered) ...[
                _QueueCard(
                  order: r.order,
                  priority: r.priority,
                  onTap: () => widget.onOpenOrder?.call(r.order.id),
                ),
                const SizedBox(height: 8),
              ],
              if (filtered.isEmpty)
                const D1Empty(
                  title: 'مفيش حاجة في الفلتر ده',
                  message: 'جرّب «الكل».',
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// صف في الطابور: مين، ليه واقف هنا، وإيه الخطوة الجاية.
class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.order,
    required this.priority,
    this.onTap,
  });

  final EmployeeOrder order;
  final D1Priority priority;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = StaffText.of(context);
    final bad = priority.score == 0;
    return D1Card(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bad ? AppColors.errorTint : AppColors.staffQuiet,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  priority.label,
                  style: t.s(
                    11,
                    FontWeight.w700,
                    bad ? AppColors.staffBadText : AppColors.staffLabel,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.customerName,
                  style: t.s(14, FontWeight.w700, AppColors.heading),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                order.orderNumber,
                style: t.s(12, FontWeight.w700, AppColors.staffQuietText),
                textDirection: TextDirection.ltr,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            priority.reason,
            style: t.s(12, FontWeight.w400, AppColors.staffQuietText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.arrow_back, size: 14, color: AppColors.primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  priority.action,
                  style: t.s(13, FontWeight.w600, AppColors.primary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                order.total > 0 ? formatEgpAr(order.total) : 'من غير سعر',
                style: t.s(12, FontWeight.w700, AppColors.heading),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

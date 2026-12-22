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
import 'd1_board.dart';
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
  static const _filters = ['الكل', 'متأخر', 'مستني مني'];

  /// فلتر سريع: الكل / متأخر / مستني مني.
  int _filter = 0;

  int _countOf(D1Board board, String filter) => switch (filter) {
        'متأخر' => board.late,
        'مستني مني' => board.mine,
        _ => board.all,
      };

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(d1BoardProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الشغل', subtitle: 'مرتب بالأولوية'),
      // السحب لتحت بيجيب الطابور من الأول.
      onRefresh: () async {
        ref.invalidate(employeeOrdersProvider);
        try {
          await ref.read(employeeOrdersProvider.future);
        } catch (_) {
          // الخطأ بيظهر في حالة الشاشة نفسها.
        }
      },
      body: board.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          onRetry: () => ref.invalidate(employeeOrdersProvider),
        ),
        data: _body,
      ),
    );
  }

  Widget _body(D1Board board) {
    if (board.all == 0) {
      return const D1Empty(
        title: 'مفيش شغل دلوقتي',
        message: 'أول ما يوصل طلب جديد هيظهر هنا على طول.',
      );
    }

    final rows = board.filtered(_filter);
    // نفس الشكل بالحرف: شريط الفلاتر أول عنصر جوه القايمة، وتحته الكروت.
    // الفرق إن كل صف بيتبني وقت ما يظهر على الشاشة بدل ما الـ٣٠٠ كلهم
    // يتبنوا مع كل إعادة رسم.
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
      itemCount: 1 + rows.length + (rows.isEmpty ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            children: [
              Row(
                children: [
                  for (final f in _filters)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: StaffChip(
                        label: '$f (${formatNumberAr(_countOf(board, f))})',
                        selected: _filter == _filters.indexOf(f),
                        onTap: () => setState(
                          () => _filter = _filters.indexOf(f),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const SizedBox(height: D1.gap),
            ],
          );
        }
        if (index > rows.length) {
          return const D1Empty(
            title: 'مفيش حاجة في الفلتر ده',
            message: 'جرّب «الكل».',
          );
        }
        final row = rows[index - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _QueueCard(
            order: row.order,
            priority: row.priority,
            onTap: () => widget.onOpenOrder?.call(row.order.id),
          ),
        );
      },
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
          const SizedBox(height: 3),
          Text(
            priority.reason,
            style: t.s(12, FontWeight.w400, AppColors.staffQuietText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 5),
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

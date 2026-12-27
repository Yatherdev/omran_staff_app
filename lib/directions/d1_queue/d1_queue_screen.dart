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

/// إيه اللي القايمة بتعرضه. الكارت اللي المستخدم داس عليه هو اللي بيحددها،
/// فكل كارت بيفتح قايمة واحدة بس.
enum D1QueueScope { all, mine, pool, depositDue, waitingCustomer }

class D1QueueScreen extends ConsumerStatefulWidget {
  const D1QueueScreen({
    super.key,
    this.onOpenOrder,
    this.scope = D1QueueScope.all,
  });

  final D1QueueScope scope;

  /// لما المستخدم يدوس على طلب — الشاشة اللي بعدها (شاشة الطلب).
  final void Function(String orderId)? onOpenOrder;

  @override
  ConsumerState<D1QueueScreen> createState() => _D1QueueScreenState();
}

class _D1QueueScreenState extends ConsumerState<D1QueueScreen> {
  /// تصنيف الشغل المختار — مفتاح من `d1Filters` («الكل» في الأول).
  String _filter = 'all';

  /// ترتيب القايمة. «الأهم» هو اللي كان الشاشة بتعمله قبل كده.
  D1Sort _sort = D1Sort.priority;

  /// بحث برقم الطلب أو اسم العميل — الطلبات بتضيع في القايمة من غيره.
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(d1BoardProvider);
    return D1Scaffold(
      appBar: StaffAppBar(
        title: switch (widget.scope) {
          D1QueueScope.all => 'الشغل',
          D1QueueScope.mine => 'طلباتي',
          D1QueueScope.pool => 'الطلبات الجديدة',
          D1QueueScope.depositDue => 'مستنية دفعة مقدمة',
          D1QueueScope.waitingCustomer => 'مستنية رد العميل',
        },
        subtitle: _sort.hint,
      ),
      // السحب لتحت بيجيب الطابور من الأول.
      onRefresh: () async {
        ref.invalidate(employeeOrdersProvider);
        ref.invalidate(d1OpenVisitsProvider);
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
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(employeeOrdersProvider),
        ),
        data: _body,
      ),
    );
  }

  /// صفوف الطابور بعد التقصير على الكارت اللي اتفتح.
  List<D1BoardRow> _scopedRows(D1Board board) {
    switch (widget.scope) {
      case D1QueueScope.all:
        return board.rows;
      case D1QueueScope.mine:
        return [
          for (final r in board.rows)
            if (!r.order.isPool) r
        ];
      case D1QueueScope.pool:
        return [
          for (final r in board.rows)
            if (r.order.isPool) r
        ];
      case D1QueueScope.depositDue:
        return [
          for (final r in board.rows)
            if (!r.order.isPool &&
                r.order.paid <= 0 &&
                r.order.remaining > 0 &&
                const {'contracted', 'in_production'}.contains(r.order.status))
              r
        ];
      case D1QueueScope.waitingCustomer:
        return [
          for (final r in board.rows)
            if (!r.order.isPool &&
                const {
                  'quoted',
                  'negotiating',
                  'verification_requested',
                  'awaiting_contract',
                  'awaiting_customer'
                }.contains(r.order.status))
              r
        ];
    }
  }

  Widget _body(D1Board board) {
    final scoped = _scopedRows(board);
    if (scoped.isEmpty) {
      return D1Empty(
        title: switch (widget.scope) {
          D1QueueScope.all => 'مفيش شغل دلوقتي',
          D1QueueScope.mine => 'مفيش طلب في طابورك',
          D1QueueScope.pool => 'مفيش طلبات جديدة مشتركة',
          D1QueueScope.depositDue => 'مفيش طلب مستني مقدمة',
          D1QueueScope.waitingCustomer => 'مفيش طلب مستني رد العميل',
        },
        message: 'أول ما يوصل حاجة هنا هتظهر على طول.',
      );
    }
    if (board.all == 0) {
      return const D1Empty(
        title: 'مفيش شغل دلوقتي',
        message: 'أول ما يوصل طلب جديد هيظهر هنا على طول.',
      );
    }

    final q = _query.trim().toLowerCase();
    final chip = d1Filters.firstWhere((f) => f.key == _filter,
        orElse: () => d1Filters.first);
    final chipRows = [
      for (final r in scoped)
        if (chip.match(r, board.visits.contains(r.order.id))) r
    ];
    final rows = [
      for (final r in d1SortedRows(chipRows, _sort))
        if (q.isEmpty ||
            r.order.orderNumber.toLowerCase().contains(q) ||
            r.order.customerName.toLowerCase().contains(q))
          r,
    ];
    // نفس الشكل بالحرف: شريط الفلاتر أول عنصر جوه القايمة، وتحته الكروت.
    // الفرق إن كل صف بيتبني وقت ما يظهر على الشاشة بدل ما الـ٣٠٠ كلهم
    // يتبنوا مع كل إعادة رسم.
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
      itemCount: 1 + rows.length + (rows.isEmpty ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          // شريط التصنيفات كامل: كل تصنيف حقيقي في الشغل وعدده الحقيقي.
          // بيلف على سطور بدل ما يتزحلق، فمفيش تصنيف بيتقص على أي مقاس.
          return Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'دوّر برقم الطلب أو اسم العميل',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in d1Filters)
                    StaffChip(
                      label: f.label,
                      count: board.countOf(f.key),
                      selected: _filter == f.key,
                      onTap: () => setState(() => _filter = f.key),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // سطر الترتيب: تحكم واحد واضح — أهم / أقدم / أحدث.
              Row(
                children: [
                  Text(
                    'الترتيب',
                    style: StaffText.of(context)
                        .s(12, FontWeight.w400, AppColors.staffQuietText),
                  ),
                  const SizedBox(width: 6),
                  for (final s in D1Sort.values)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: StaffChip(
                        label: s.label,
                        selected: _sort == s,
                        onTap: () => setState(() => _sort = s),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: D1.gap),
            ],
          );
        }
        if (index > rows.length) {
          return const D1Empty(
            title: 'مفيش حاجة في التصنيف ده',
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

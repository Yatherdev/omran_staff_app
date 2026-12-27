// اتجاه ١ — الطلبات: القايمة واللي محتاج تصرف عليه.
//
// الطلبات كانت بتضيع في بعضها: قايمة واحدة طويلة من غير بحث ولا تجميع.
// دلوقتي فيه بحث برقم الطلب أو اسم العميل، وتجميع بالحالة بعدّاد كل حالة،
// وترتيب واضح — فتلاقي الطلب اللي بتدور عليه في ثانية.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/staff_controls.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../../presentation/staff/staff_toast.dart';
import 'd1_states.dart';
import 'd1_tokens.dart';
import 'd1_widgets.dart';
import 'manager_order_detail_screen.dart';

class D1ManagerOrdersScreen extends ConsumerStatefulWidget {
  const D1ManagerOrdersScreen({super.key});

  @override
  ConsumerState<D1ManagerOrdersScreen> createState() =>
      _D1ManagerOrdersScreenState();
}

class _D1ManagerOrdersScreenState extends ConsumerState<D1ManagerOrdersScreen> {
  String _query = '';
  String _status = 'all';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(managerOrdersProvider);
    return D1Scaffold(
      appBar: const StaffAppBar(title: 'الطلبات', subtitle: 'كل الطلبات المفتوحة'),
      body: data.when(
        loading: () => const D1Loading(),
        error: (e, _) => D1Error(
          message: staffErrorMessage(e),
          detail: staffErrorDetail(e),
          onRetry: () => ref.invalidate(managerOrdersProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const D1Empty(
              title: 'مفيش حاجة هنا',
              message: 'الطلبات الأقدم بتظهر الأول.',
            );
          }
          final q = _query.trim().toLowerCase();
          final byStatus = [
            for (final o in list)
              if (_status == 'all' || o.status == _status) o,
          ];
          final shown = [
            for (final o in byStatus)
              if (q.isEmpty ||
                  o.orderNumber.toLowerCase().contains(q) ||
                  o.customerName.toLowerCase().contains(q))
                o,
          ];
          // الحالات اللي موجودة فعلًا في الطلبات، بعدّاد كل واحدة.
          final statuses = <String, int>{};
          for (final o in list) {
            statuses[o.status] = (statuses[o.status] ?? 0) + 1;
          }
          final statusKeys = statuses.keys.toList()..sort();
          return ListView(
            padding: const EdgeInsets.fromLTRB(D1.gutter, 12, D1.gutter, 12),
            children: [
              D1Card(
                child: Row(
                  children: [
                    D1Stat(label: 'طلبات', value: formatNumberAr(list.length)),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'متأخر',
                      value: formatNumberAr(list.where((o) => o.isLate).length),
                      tone: D1StatTone.bad,
                    ),
                    const SizedBox(width: 12),
                    D1Stat(
                      label: 'عليها فلوس',
                      value: formatNumberAr(list.where((o) => o.remaining > 0).length),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'دوّر برقم الطلب أو اسم العميل',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StaffChip(
                    label: 'الكل',
                    count: list.length,
                    selected: _status == 'all',
                    onTap: () => setState(() => _status = 'all'),
                  ),
                  for (final s in statusKeys)
                    StaffChip(
                      label: d1StatusAr(s),
                      count: statuses[s] ?? 0,
                      selected: _status == s,
                      onTap: () => setState(() => _status = s),
                    ),
                ],
              ),
              const SizedBox(height: D1.gap),
              if (shown.isEmpty)
                const D1Empty(
                  title: 'مفيش طلب بالوصف ده',
                  message: 'جرّب رقم طلب تاني أو اختار «الكل».',
                ),
              for (final row in shown.take(60)) ...[
                D1RowCard(
                  title: row.orderNumber,
                  subtitle: [
                    row.customerName,
                    if (row.categoryName.isNotEmpty) row.categoryName,
                    row.stageLabel,
                    if (row.isLate && row.daysLate > 0) 'فات ${formatNumberAr(row.daysLate)} يوم',
                  ].where((x) => x.isNotEmpty).join(' · '),
                  money: row.remaining > 0 ? 'متبقي ${formatEgpAr(row.remaining)}' : '',
                  status: d1StatusAr(row.status),
                  amount: row.total > 0 ? formatEgpAr(row.total) : '',
                  flag: row.isLate ? 'متأخر' : '',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          D1ManagerOrderDetailScreen(orderId: row.id))),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

// الطابور محسوب مرة واحدة مع البيانات، مش مع كل rebuild.
//
// الفجوة اللي بيحلها: الشاشة كانت بتعيد حساب أولوية كل طلب وترتيب القايمة
// وعدّادات الفلاتر في كل `build` — يعني مع كل ضغطة على فلتر أو أي إعادة رسم
// للشاشة، لـ٣٠٠ طلب كلهم. دلوقتي الحساب بيحصل مرة واحدة لما البيانات توصل،
// والشاشة بترسم اللي مطلوب بس.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/staff/employee/employee_repository.dart';
import 'd1_tokens.dart';

/// صف جاهز للعرض: الطلب + أولويته.
typedef D1BoardRow = ({EmployeeOrder order, D1Priority priority});

/// الطابور الجاهز: الصفوف مرتبة بالأولوية، والأعداد محسوبة.
class D1Board {
  const D1Board({required this.rows, required this.late, required this.mine});

  /// الطلبات اللي لسه شغّالة، مرتبة بالأولوية.
  final List<D1BoardRow> rows;

  /// عدد المتأخر (أولوية ٠).
  final int late;

  /// عدد اللي مستني مني (أولوية ٢ أو أقل).
  final int mine;

  int get all => rows.length;

  /// فلتر سريع: ٠ الكل، ١ متأخر، ٢ مستني مني.
  List<D1BoardRow> filtered(int filter) => switch (filter) {
        1 => [
            for (final r in rows)
              if (r.priority.score == 0) r,
          ],
        2 => [
            for (final r in rows)
              if (r.priority.score <= 2) r,
          ],
        _ => rows,
      };
}

/// الطابور من `employeeOrdersProvider`: بيحسب مرة واحدة لكل تحميل بيانات.
final d1BoardProvider = Provider<AsyncValue<D1Board>>((ref) {
  return ref.watch(employeeOrdersProvider).whenData((allOrders) {
    // الطلبات اللي خلصت (اتسلمت/اتقفلت/اتلغت/اترفضت) مابتقعدش في الطابور.
    final rows = <D1BoardRow>[
      for (final o in allOrders)
        if (!d1OrderIsDone(o.status))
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

    var late = 0;
    var mine = 0;
    for (final r in rows) {
      if (r.priority.score == 0) late++;
      if (r.priority.score <= 2) mine++;
    }
    return D1Board(rows: rows, late: late, mine: mine);
  });
});

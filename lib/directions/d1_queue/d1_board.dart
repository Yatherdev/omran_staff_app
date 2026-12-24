// الطابور محسوب مرة واحدة مع البيانات، مش مع كل rebuild.
//
// الفجوة اللي بيحلها: الشاشة كانت بتعيد حساب أولوية كل طلب وترتيب القايمة
// وعدّادات الفلاتر في كل `build` — يعني مع كل ضغطة على فلتر أو أي إعادة رسم
// للشاشة، لـ٣٠٠ طلب كلهم. دلوقتي الحساب بيحصل مرة واحدة لما البيانات توصل،
// والشاشة بترسم اللي مطلوب بس.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/auth_repository.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/staff_realtime.dart';
import 'd1_tokens.dart';

/// صف جاهز للعرض: الطلب + أولويته.
typedef D1BoardRow = ({EmployeeOrder order, D1Priority priority});

/// تصنيف واحد في شريط الشغل: المفتاح، الاسم اللي على الشاشة، وشرطه.
///
/// التصنيفات دي هي تصنيفات الطلب الحقيقية عندنا — مش تخمين على الحالة.
/// «المعاينة» مثلًا معناها الطلبات اللي ليها زيارة أو قياس مستني، والعدد
/// بيتحسب من حجوزات الطلب نفسها مش من كلمة في الحالة.
class D1Filter {
  const D1Filter({required this.key, required this.label, required this.match});

  final String key;
  final String label;
  final bool Function(D1BoardRow row, bool hasOpenVisit) match;
}

/// ترتيب الشريط: «الكل» الأول وبعده مسار الطلب من أوله لآخره.
final List<D1Filter> d1Filters = <D1Filter>[
  D1Filter(key: 'all', label: 'الكل', match: (r, _) => true),
  D1Filter(
    key: 'chat',
    label: 'المحادثة',
    match: (r, _) => r.order.lastMessageAt != null,
  ),
  D1Filter(
    key: 'new',
    label: 'الحاجة الجديدة',
    match: (r, _) => const {'new', 'submitted'}.contains(r.order.status),
  ),
  D1Filter(key: 'visit', label: 'المعاينة', match: (r, visit) => visit),
  D1Filter(
    key: 'review',
    label: 'المراجعة',
    match: (r, _) => r.order.status == 'in_review',
  ),
  D1Filter(
    key: 'quotes',
    label: 'عروض السعر',
    match: (r, _) => const {
      'quoted',
      'negotiating',
      'verification_requested',
    }.contains(r.order.status),
  ),
  D1Filter(
    key: 'contract',
    label: 'العقد',
    match: (r, _) =>
        const {'awaiting_contract', 'contracted'}.contains(r.order.status),
  ),
  D1Filter(
    key: 'production',
    label: 'التصنيع',
    match: (r, _) => r.order.status == 'in_production',
  ),
  D1Filter(
    key: 'delivery',
    label: 'التسليم',
    match: (r, _) => r.order.status == 'ready_for_delivery',
  ),
  D1Filter(
    key: 'late',
    label: 'متأخر',
    match: (r, _) => r.priority.score == 0,
  ),
];

/// الطابور الجاهز: الصفوف مرتبة بالأولوية، والأعداد محسوبة لكل تصنيف.
class D1Board {
  const D1Board({
    required this.rows,
    required this.counts,
    required this.visits,
  });

  /// الطلبات اللي لسه شغّالة، مرتبة بالأولوية.
  final List<D1BoardRow> rows;

  /// عدد كل تصنيف، بمفتاحه في [d1Filters].
  final Map<String, int> counts;

  /// الطلبات اللي ليها معاينة (زيارة/قياس) مستنية.
  final Set<String> visits;

  int get all => rows.length;

  /// عدد المتأخر (أولوية ٠).
  int get late => counts['late'] ?? 0;

  /// عدد اللي مستني مني (أولوية ٢ أو أقل).
  int get mine => rows.where((r) => r.priority.score <= 2).length;

  int countOf(String key) => counts[key] ?? 0;

  /// صفوف تصنيف واحد. أي مفتاح مش معروف بيرجع الكل بدل ما يفضّي الشاشة.
  List<D1BoardRow> filtered(String key) {
    final f = d1Filters.where((x) => x.key == key).firstOrNull;
    if (f == null || f.key == 'all') return rows;
    return [
      for (final r in rows)
        if (f.match(r, visits.contains(r.order.id))) r,
    ];
  }
}

/// ترتيب الطابور: الأهم (زي ما هو)، الأقدم، الأحدث.
///
/// الفجوة اللي بيحلها: الطابور كان مرتب بالأولوية وبس، ومفيش أي طريقة
/// تشوفه بالتاريخ — لا الأقدم مستني ولا آخر اللي وصل.
enum D1Sort { priority, oldest, newest }

extension D1SortText on D1Sort {
  /// الاسم على الزر.
  String get label => switch (this) {
        D1Sort.priority => 'الأهم',
        D1Sort.oldest => 'الأقدم',
        D1Sort.newest => 'الأحدث',
      };

  /// سطر الهيدر اللي بيقول الترتيب الحالي.
  String get hint => switch (this) {
        D1Sort.priority => 'مرتب بالأهم',
        D1Sort.oldest => 'مرتب بالأقدم',
        D1Sort.newest => 'مرتب بالأحدث',
      };
}

/// نفس الصفوف بترتيب تاني. «الأهم» بيسيب ترتيب اللوحة زي ما هو،
/// والتساوي في الأولوية بيتحل بالأقدم.
List<D1BoardRow> d1SortedRows(List<D1BoardRow> rows, D1Sort sort) {
  final out = <D1BoardRow>[...rows];
  int byCreated(D1BoardRow a, D1BoardRow b) =>
      a.order.createdAt.compareTo(b.order.createdAt);
  switch (sort) {
    case D1Sort.priority:
      out.sort((a, b) {
        final c = a.priority.score.compareTo(b.priority.score);
        return c != 0 ? c : byCreated(a, b);
      });
    case D1Sort.oldest:
      out.sort(byCreated);
    case D1Sort.newest:
      out.sort((a, b) => byCreated(b, a));
  }
  return out;
}

/// الطلبات اللي ليها زيارة أو قياس مستني (requested/confirmed).
///
/// الحجوزات دي موجودة في القاعدة ومسموح للموظف يقراها، والطابور مش بيجيبها
/// في نداءه، فبنجيبها في نداء واحد للطلبات اللي على الشاشة بس. لو القراءة
/// فشلت، الشاشة بتكمل من غيرها بدل ما تقع.
final d1OpenVisitsProvider = FutureProvider<Set<String>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffOrdersTickProvider);
  final orders = await ref.watch(employeeOrdersProvider.future);
  final ids = <String>[
    for (final o in orders)
      if (!d1OrderIsDone(o.status)) o.id,
  ];
  if (ids.isEmpty) return const <String>{};
  try {
    final rows = await Supabase.instance.client
        .from('bookings')
        .select('request_id, kind, status')
        .inFilter('request_id', ids)
        // المعاينة في القاعدة نوعها 'inspection' — الحجز اللي بيتعمل من طلب
        // المعاينة بيتسجل كده، مش 'visit' ولا 'measurement'، فالطابور كان
        // مايشوفهاش.
        .inFilter('kind', const ['inspection', 'visit', 'measurement'])
        .inFilter('status', const ['requested', 'confirmed'])
        .timeout(const Duration(seconds: 15));
    return <String>{
      for (final r in rows as List)
        if ((r as Map)['request_id'] != null) '${r['request_id']}',
    };
  } catch (_) {
    return const <String>{};
  }
});

/// الطابور من `employeeOrdersProvider`: بيحسب مرة واحدة لكل تحميل بيانات.
final d1BoardProvider = FutureProvider<D1Board>((ref) async {
  final allOrders = await ref.watch(employeeOrdersProvider.future);
  final visits = await ref.watch(d1OpenVisitsProvider.future);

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

  final counts = <String, int>{};
  for (final f in d1Filters) {
    counts[f.key] = 0;
    for (final r in rows) {
      if (f.match(r, visits.contains(r.order.id))) counts[f.key] = counts[f.key]! + 1;
    }
  }
  return D1Board(rows: rows, counts: counts, visits: visits);
});

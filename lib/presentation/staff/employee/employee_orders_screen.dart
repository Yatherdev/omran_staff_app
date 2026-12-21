// شاشة «قائمة الطلبات» (الرئيسية للموظف).
//
// البنية: الشاشة + هيدر/تابs + كارت الطلب + الكارت القديم في ملفات part
// (employee_orders_chrome / _card / _legacy). البيانات والـproviders
// في employee_repository.dart (المجلس employee_repository_board.dart).
//
// التوكنات من core/theme/theme.dart: AppColors · AppSpace · StaffText.of(context)
// · StaffMetrics · StaffBreakpoints. الويدجتس المشتركة من
// staff_scaffold / staff_data_display / staff_feedback / staff_controls.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/formatters.dart';
import '../../../core/theme/theme.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_labels.dart';
import '../staff_metrics.dart';
import '../staff_progressive.dart';
import '../staff_scaffold.dart';
import 'employee_order_detail_screen.dart';
import 'employee_order_screens.dart';
import 'employee_repository.dart';

part 'employee_orders_chrome.dart';
part 'employee_orders_card.dart';
part 'employee_orders_legacy.dart';

// ---------------------------------------------------------------------------
// البيانات
// ---------------------------------------------------------------------------

/// نص آمن من أي قيمة جاية من السيرفر (null بتبقى فاضي).

/// أقسام الشاشة التلاتة، بالترتيب.
enum _Section { act, working, done }

// ---------------------------------------------------------------------------
// الشاشة
// ---------------------------------------------------------------------------

/// تبويبات الشاشة التسعة، بترتيب التصميم.
const List<String> _tabLabels = [
  'الكل',
  'جديد',
  'عرض سعر',
  'متفق عليه',
  'في التصنيع',
  'جاهز للتسليم',
  'متأخر',
  'متسلم',
  'خلصت',
];

/// تاب «متأخر» — بياخد النقطة الحمرا.
const int _lateTabIndex = 6;

/// التاب اللي الطلب بيدخل فيه. «متأخر» طبقة فوق التابات التانية،
/// عشان كده مجموعه مش لازم يساوي «الكل».
bool _belongsToTab(EmployeeOrderRow order, int tab) {
  switch (tab) {
    case 1:
      return order.status == 'submitted' || order.status == 'in_review';
    case 2:
      return order.status == 'awaiting_customer' ||
          order.status == 'quoted' ||
          order.status == 'negotiating' ||
          order.status == 'verification_requested';
    case 3:
      return order.status == 'awaiting_contract' || order.status == 'contracted';
    case 4:
      return order.status == 'in_production';
    case 5:
      return order.status == 'ready_for_delivery';
    case 6:
      return order.isLate;
    case 7:
      return order.status == 'delivered'; // المقفول بياخد تاب «مقفولة» لوحده
    case 8:
      return order.status == 'closed' ||
          order.status == 'cancelled' ||
          order.status == 'rejected';
    default:
      return true;
  }
}

/// الطلب بيروح قسم واحد بس، والقسم جاي من الحالة (قسم ٩.٤ و٩.٥).
_Section _sectionOf(String status) {
  switch (status) {
    case 'submitted':
    case 'in_review':
    case 'awaiting_customer':
    case 'quoted':
    case 'negotiating':
    case 'verification_requested':
    case 'ready_for_delivery':
      return _Section.act;
    case 'awaiting_contract':
    case 'contracted':
    case 'in_production':
      return _Section.working;
    default:
      return _Section.done;
  }
}

String _sectionTitle(_Section section) {
  switch (section) {
    case _Section.act:
      return 'محتاج تصرّف منك';
    case _Section.working:
      return 'شغّال';
    case _Section.done:
      return 'خلصت';
  }
}

class EmployeeOrdersScreen extends ConsumerStatefulWidget {
  const EmployeeOrdersScreen({super.key});

  @override
  ConsumerState<EmployeeOrdersScreen> createState() =>
      _EmployeeOrdersScreenState();
}

class _EmployeeOrdersScreenState extends ConsumerState<EmployeeOrdersScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(employeeOrdersBoardProvider);
    final orders = async.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: _OrdersAppBar(
        count: orders?.length,
        onClose: () => Navigator.of(context).maybePop(),
      ),
      body: Column(
        children: [
          _OrdersTabs(
            counts: orders == null ? null : _tabCounts(orders),
            selected: _tab,
            onSelect: (index) => setState(() => _tab = index),
          ),
          Expanded(child: _body(async)),
        ],
      ),
    );
  }

  /// عدّادات التابات بتتحسب من نفس الليستة اللي بترسم الكروت، لفة واحدة.
  List<int> _tabCounts(List<EmployeeOrderRow> orders) => [
        for (var tab = 0; tab < _tabLabels.length; tab++)
          orders.where((order) => _belongsToTab(order, tab)).length,
      ];

  Widget _body(AsyncValue<List<EmployeeOrderRow>> async) {
    return async.when(
      loading: () => _frame(const StaffLoadingTable(rows: 6)),
      error: (error, stack) => _frame(StaffErrorState(
        message: 'حصل خطأ في تحميل الطلبات',
        onRetry: () => ref.invalidate(employeeOrdersBoardProvider),
      )),
      data: (orders) => _list(orders),
    );
  }

  Widget _list(List<EmployeeOrderRow> orders) {
    final list = orders.where((order) => _belongsToTab(order, _tab)).toList();

    if (list.isEmpty) {
      return _frame(
        const StaffEmptyState(
          title: 'مفيش طلبات هنا',
          message: 'لما يوصلك طلب جديد هيظهر هنا بالأولوية.',
        ),
      );
    }

    final children = <Widget>[];
    for (final section in _Section.values) {
      final rows =
          list.where((order) => _sectionOf(order.status) == section).toList();
      if (rows.isEmpty) continue;
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: AppSpace.x6));
      }
      children.add(
        _SectionHeader(title: _sectionTitle(section), count: rows.length),
      );
      children.add(const SizedBox(height: AppSpace.x3));
      children.add(StaffProgressive(
        items: rows,
        builder: (item) {
          final order = item as EmployeeOrderRow;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.x3),
            child: _OrderCard(order: order, onTap: () => _open(order)),
          );
        },
      ));
    }

    final hasMore = ref.watch(employeeOrdersHasMoreProvider);
    if (hasMore) {
      children.add(StaffLoadMore(
        onVisible: () => ref.read(employeeOrdersPageProvider.notifier).state++,
      ));
    }

    final bp = StaffBreakpoints.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: StaffMetrics.contentList),
        child: RefreshIndicator(
          onRefresh: () async {
            // السحب لتحت بيرجّع القايمة لأول صفحة قبل ما يحدّث.
            ref.read(employeeOrdersPageProvider.notifier).state = 1;
            ref.invalidate(employeeOrdersBoardProvider);
          },
          color: AppColors.primary,
          backgroundColor: AppColors.staffCard,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: StaffMetrics.bodyPadding(bp),
            children: children,
          ),
        ),
      ),
    );
  }

  /// عمود المحتوى: عرض محدود زي StaffBody + حشو حسب المقاس، وبيسكرول
  /// عشان السكيلتون والحالات ما تعملش overflow على الشاشات القصيرة.
  Widget _frame(Widget child) {
    final bp = StaffBreakpoints.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: StaffMetrics.contentList),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: StaffMetrics.bodyPadding(bp),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }

  void _open(EmployeeOrderRow order) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => order.untouched
          ? EmployeeIntakeScreen(orderId: order.id)
          : EmployeeOrderDetailScreen(orderId: order.id),
    ));
  }
}
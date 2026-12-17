// شاشة «قائمة الطلبات» (الرئيسية للموظف) — الخطوة ٣ في ملف البرومبت.
//
// مكانها في المستودع:
//   lib/presentation/staff/employee/employee_orders_screen.dart
//
// بتعتمد على اللي موجود في المستودع:
//   AppColors · AppSpacing · StaffText · StaffMetrics · StaffBreakpoints
//   StaffIconButton (staff_scaffold.dart) · StaffCard (staff_data_display.dart)
//   StaffEmptyState · StaffErrorState · StaffLoadingTable (staff_feedback.dart)
//   formatNumberAr · formatEgpAr · formatDateAr · formatTimeAr · toArabicDigits (core/formatters.dart)
//   journeyBudgetAr (staff_journey_v2.dart) · requestStatusAr · bookingKindAr (staff_labels.dart)
//   authStateProvider (data/auth_repository.dart) · staffDbTickProvider (staff_realtime.dart)
//
// حاجة واحدة قبل التشغيل: البرتقالي اللي في التصميم (قسم ٢ من البرومبت) لسه
// مش موجود في theme/colors.dart، بيتضاف مرة واحدة هناك وبعدها الكود ده يشتغل:
//   static const Color staffCta = Color(0xFFC46A34);
//   static const Color staffBadgeOrangeFill = Color(0xFFFBEDE1);
//   static const Color staffBadgeOrangeText = Color(0xFFB0511F);
//
// ملاحظة تانية: الودجتس المشتركة (_StatusBadge · _MoneyStrip · _QuietLine · _ActionBar)
// مكانها الطبيعي employee_units_widgets.dart حسب قسم ٩.١ و١٢.٦، وحطّيتها هنا
// لأن التسليم ملف واحد.
//
// ملاحظة تالتة: StaffScaffold بيقبل StaffAppBar بس، والشاشة دي محتاجة عدّاد
// «٩ طلبات» جوه سطر العنوان، فبنستخدم Scaffold عادي بنفس إعدادات StaffScaffold.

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
      return order.status == 'delivered';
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
      for (var i = 0; i < rows.length; i++) {
        if (i > 0) children.add(const SizedBox(height: AppSpace.x3));
        final order = rows[i];
        children.add(_OrderCard(order: order, onTap: () => _open(order)));
      }
    }

    final bp = StaffBreakpoints.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: StaffMetrics.contentList),
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(employeeOrdersBoardProvider),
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
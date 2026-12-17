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
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/formatters.dart';
import '../../../data/auth_repository.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../../../core/theme/theme.dart';
import '../staff_controls.dart';
import '../staff_data_display.dart';
import '../staff_feedback.dart';
import '../staff_journey_v2.dart';
import '../staff_labels.dart';
import '../staff_metrics.dart';
import '../staff_realtime.dart';
import '../staff_scaffold.dart';
import 'employee_order_detail_screen.dart';
import 'employee_order_screens.dart';
import 'employee_repository.dart';

// ---------------------------------------------------------------------------
// البيانات
// ---------------------------------------------------------------------------

/// نص آمن من أي قيمة جاية من السيرفر (null بتبقى فاضي).
String _text(dynamic value) => value == null ? '' : '$value';

/// أقسام الشاشة التلاتة، بالترتيب.
enum _Section { act, working, done }

/// صف واحد في قائمة الطلبات — كل حاجة الكارت بيرسمها، من نفس الـquery.
/// المصادر زي قسم ٣ في البرومبت: requests · profiles · categories · quotes ·
/// quote_versions · order_payments · order_contracts · request_status_history ·
/// tasks · bookings · order_stages.
class EmployeeOrderRow {
  const EmployeeOrderRow({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.categoryName,
    required this.areaText,
    required this.status,
    required this.budgetBand,
    required this.total,
    required this.paid,
    required this.isLate,
    required this.daysLate,
    required this.untouched,
    required this.submittedAt,
    required this.lastMoveStatus,
    required this.lastMoveAt,
    required this.openTaskTitle,
    required this.bookingKind,
    required this.bookingAt,
    required this.deliveryDate,
    required this.handoverOn,
  });

  final String id;
  final String orderNumber;
  final String customerName;
  final String categoryName;
  final String areaText;
  final String status;
  final String? budgetBand;

  /// quote_versions.total — null معناها لسه من غير سعر (مش صفر).
  final num? total;

  /// مجموع order_payments اللي state = paid.
  final num paid;

  final bool isLate;
  final int daysLate;
  final bool untouched;
  final DateTime? submittedAt;

  /// request_status_history: آخر حركة (to_status + created_at).
  final String? lastMoveStatus;
  final DateTime? lastMoveAt;

  /// tasks.title لو فيه تاسك مفتوح على الطلب.
  final String? openTaskTitle;

  /// bookings: أقرب حجز مستني تأكيد.
  final String? bookingKind;
  final DateTime? bookingAt;

  /// order_contracts.delivery_date.
  final DateTime? deliveryDate;

  /// order_stages: تاريخ التسليم الفعلي (stage_key = handover).
  final DateTime? handoverOn;

  /// الباقي بيتحسب في Dart من الرقمين اللي على الشاشة (قاعدة الفلوس ٢).
  num? get remaining => total == null ? null : total! - paid;

  bool get isDone =>
      status == 'delivered' ||
      status == 'closed' ||
      status == 'cancelled' ||
      status == 'rejected';

  /// المرحلة المالية (قسم ٤): budget / quote / agreed.
  String get moneyPhase {
    switch (status) {
      case 'submitted':
      case 'in_review':
      case 'awaiting_customer':
        return 'budget';
      case 'quoted':
      case 'negotiating':
      case 'verification_requested':
        return 'quote';
      case 'cancelled':
      case 'rejected':
        return paid > 0 ? 'agreed' : 'budget';
      default:
        return 'agreed';
    }
  }

  /// «المطلوب منك» (قسم ٩.٥): التاسك المفتوح الأول، وبعده خريطة الحالة.
  String? get actionText {
    final task = openTaskTitle?.trim() ?? '';
    if (task.isNotEmpty) return task;
    switch (status) {
      case 'submitted':
        if (orderNumber.trim().isEmpty || areaText.trim().isEmpty) {
          return 'كمّل بيانات الطلب';
        }
        return 'ارفع الطلب وابعت عرض السعر';
      case 'in_review':
        return 'راجع الطلب وحدّد الخطوة الجاية';
      case 'awaiting_customer':
        return 'مستني رد العميل — تابع لو عدّى يومين';
      case 'quoted':
        return 'كمّل عرض السعر وابعته للعميل';
      case 'negotiating':
        return 'راجع تفاوض العميل';
      case 'verification_requested':
        return 'ردّ على طلب التوثيق';
      case 'ready_for_delivery':
        return 'حدّد موعد التسليم';
      default:
        return null;
    }
  }

  /// السطر الهادي لما مفيش تصرّف مطلوب من الموظف (قسم ٩.٦).
  String? get quietLine {
    if (actionText != null) return null;
    switch (status) {
      case 'awaiting_contract':
      case 'contracted':
        if (bookingKind != null && bookingAt != null) {
          return 'مستني ${bookingKindAr(bookingKind)} · '
              '${formatDateAr(bookingAt!.toIso8601String())}';
        }
        return 'مستني خطوة العميل';
      case 'in_production':
        if (deliveryDate != null) {
          return 'الورشة شغّالة · التسليم المتوقع '
              '${formatDateAr(deliveryDate!.toIso8601String())}';
        }
        return 'الورشة شغّالة · مفيش ميعاد تسليم مسجّل';
      case 'delivered':
        if (handoverOn != null) {
          return 'اتسلم · الضمان يبدأ '
              '${formatDateAr(handoverOn!.toIso8601String())}';
        }
        if (deliveryDate != null) {
          return 'اتسلم · الضمان يبدأ '
              '${formatDateAr(deliveryDate!.toIso8601String())}';
        }
        return 'اتسلم';
      case 'closed':
        final left = remaining ?? 0;
        if (left > 0) return 'الطلب مقفول · فيه باقي ${formatEgpAr(left)}';
        return 'الطلب مقفول · مفيش مستحقات';
      case 'cancelled':
      case 'rejected':
        return 'الطلب مقفول · مفيش مستحقات';
      default:
        return null;
    }
  }
}

/// كل الطلبات (غير المسودة) في رحلة واحدة، وكل الأرقام اللي الكارت محتاجها.
/// بيسمع authStateProvider و staffDbTickProvider زي باقي بروفايدرات الموظف،
/// فالتحديث من التطبيق التاني أو من زميل بيوصل من غير refresh يدوي.
final employeeOrdersBoardProvider =
    FutureProvider<List<EmployeeOrderRow>>((ref) async {
  ref.watch(authStateProvider);
  ref.watch(staffDbTickProvider);

  final client = Supabase.instance.client;
  final uid = client.auth.currentUser?.id;
  if (uid == null) return const [];

  final requestRows = await client
      .from('requests')
      .select('id, order_number, status, category_id, customer_id, budget_band, '
          'area_text, submitted_at, created_at, staff_first_action_at')
      .eq('draft', false)
      .order('created_at', ascending: false)
      .limit(300)
      .timeout(const Duration(seconds: 20)) as List;

  if (requestRows.isEmpty) return const [];
  final ids = [for (final r in requestRows) (r as Map)['id'] as String];

  final customerIds = <String>[];
  for (final r in requestRows) {
    final customerId = (r as Map)['customer_id'];
    if (customerId is String && customerId.isNotEmpty) customerIds.add(customerId);
  }

  final results = await Future.wait([
    customerIds.isEmpty
        ? Future.value(const <Map<String, dynamic>>[])
        : client
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', customerIds),
    client.from('categories').select('id, name_ar'),
    client.from('quotes').select('id, request_id, current_version_id'),
    client.from('quote_versions').select('id, quote_id, total'),
    client
        .from('order_payments')
        .select('request_id, amount_egp, state')
        .inFilter('request_id', ids),
    client
        .from('order_contracts')
        .select('request_id, delivery_date')
        .inFilter('request_id', ids),
    client
        .from('request_status_history')
        .select('request_id, to_status, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
    client
        .from('tasks')
        .select('request_id, title, status, due_at, created_at')
        .inFilter('request_id', ids)
        .inFilter('status', ['open', 'in_progress'])
        .order('created_at', ascending: false),
    client
        .from('bookings')
        .select('request_id, kind, status, scheduled_at')
        .inFilter('request_id', ids)
        .inFilter('status', ['requested', 'confirmed'])
        .order('scheduled_at', ascending: true),
    client
        .from('order_stages')
        .select('request_id, stage_key, happened_on, created_at')
        .inFilter('request_id', ids)
        .order('created_at', ascending: false),
  ]);

  final profiles = {for (final p in results[0] as List) (p as Map)['id']: p};
  final categories = {for (final c in results[1] as List) (c as Map)['id']: c};
  final versions = {for (final v in results[3] as List) (v as Map)['id']: v};

  // الإجمالي = quote_versions.total بتاع quotes.current_version_id.
  final totalByRequest = <String, num>{};
  for (final q in results[2] as List) {
    final row = q as Map;
    final version = versions[row['current_version_id']];
    final total = version is Map ? version['total'] as num? : null;
    if (total != null && total > 0) {
      totalByRequest[_text(row['request_id'])] = total;
    }
  }

  // المدفوع = مجموع order_payments.amount_egp اللي state = paid.
  final paidByRequest = <String, num>{};
  for (final p in results[4] as List) {
    final row = p as Map;
    if (row['state'] != 'paid') continue;
    final id = _text(row['request_id']);
    final amount = (row['amount_egp'] as num?) ?? 0;
    paidByRequest[id] = (paidByRequest[id] ?? 0) + amount;
  }

  final deliveryByRequest = <String, DateTime>{};
  for (final c in results[5] as List) {
    final row = c as Map;
    final date = DateTime.tryParse(_text(row['delivery_date']));
    if (date != null) deliveryByRequest[_text(row['request_id'])] = date;
  }

  final lastMoveByRequest = <String, Map>{};
  for (final h in results[6] as List) {
    final row = h as Map;
    lastMoveByRequest.putIfAbsent(_text(row['request_id']), () => row);
  }

  final taskByRequest = <String, String>{};
  for (final t in results[7] as List) {
    final row = t as Map;
    final title = row['title'];
    if (title is String && title.trim().isNotEmpty) {
      taskByRequest.putIfAbsent(_text(row['request_id']), () => title);
    }
  }

  final bookingByRequest = <String, Map>{};
  for (final b in results[8] as List) {
    final row = b as Map;
    bookingByRequest.putIfAbsent(_text(row['request_id']), () => row);
  }

  final handoverByRequest = <String, DateTime>{};
  for (final s in results[9] as List) {
    final row = s as Map;
    if (row['stage_key'] != 'handover') continue;
    final on = DateTime.tryParse(_text(row['happened_on']));
    if (on != null) handoverByRequest.putIfAbsent(_text(row['request_id']), () => on);
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final out = <EmployeeOrderRow>[];

  for (final r in requestRows) {
    final m = r as Map;
    final id = _text(m['id']);
    final status = _text(m['status']);
    final customerId = m['customer_id'];
    final profile = customerId is String ? profiles[customerId] : null;
    final categoryId = m['category_id'];
    final category = categoryId == null ? null : categories[categoryId];
    final delivery = deliveryByRequest[id];
    final terminal = status == 'delivered' ||
        status == 'closed' ||
        status == 'cancelled' ||
        status == 'rejected';
    // متأخر = ميعاد تسليم فات والطلب لسه شغّال.
    var daysLate = 0;
    if (delivery != null && delivery.isBefore(today) && !terminal) {
      daysLate = today.difference(delivery).inDays;
    }
    final late = daysLate > 0;
    final lastMove = lastMoveByRequest[id];
    final booking = bookingByRequest[id];

    out.add(EmployeeOrderRow(
      id: id,
      orderNumber: _text(m['order_number']),
      customerName: profile is Map ? _text(profile['full_name']) : '',
      categoryName: category is Map ? _text(category['name_ar']) : '',
      areaText: _text(m['area_text']),
      status: status,
      budgetBand: m['budget_band'] as String?,
      total: totalByRequest[id],
      paid: paidByRequest[id] ?? 0,
      isLate: late,
      daysLate: daysLate,
      untouched: m['staff_first_action_at'] == null,
      submittedAt: DateTime.tryParse(_text(m['submitted_at'] ?? m['created_at'])),
      lastMoveStatus: lastMove == null ? null : _text(lastMove['to_status']),
      lastMoveAt: lastMove == null
          ? null
          : DateTime.tryParse(_text(lastMove['created_at'])),
      openTaskTitle: taskByRequest[id],
      bookingKind: booking == null ? null : _text(booking['kind']),
      bookingAt: booking == null
          ? null
          : DateTime.tryParse(_text(booking['scheduled_at'])),
      deliveryDate: delivery,
      handoverOn: handoverByRequest[id],
    ));
  }

  return out;
});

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

// ---------------------------------------------------------------------------
// الهيدر
// ---------------------------------------------------------------------------

/// هيدر بني ٥٦: «الطلبات» + عدّاد «٩ طلبات» + السطر الصغير، ومربع الإغلاق
/// على الطرف التاني، وتحته خط برتقالي ٢px زي التصميم.
class _OrdersAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _OrdersAppBar({required this.count, required this.onClose});

  final int? count;
  final VoidCallback onClose;

  @override
  Size get preferredSize => const Size.fromHeight(StaffMetrics.appBarHeight);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: StaffMetrics.appBarHeight,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        border: Border(bottom: BorderSide(color: AppColors.staffCta, width: 2)),
      ),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.x4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('الطلبات', style: StaffText.of(context).appBarTitle, maxLines: 1),
                    if (count != null) ...[
                      const SizedBox(width: AppSpace.x2),
                      _OrdersCountPill(count: count!),
                    ],
                  ],
                ),
                Text(
                  'مرتبة بالأولوية: اللي محتاج تصرّف منك فوق',
                  style: StaffText.of(context).appBarSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          StaffIconButton(icon: Icons.close, onTap: onClose),
        ],
      ),
    );
  }
}

/// شيب «٩ طلبات» جوه الهيدر.
class _OrdersCountPill extends StatelessWidget {
  const _OrdersCountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.x2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffOnAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusChip),
      ),
      child: Text(
        '${formatNumberAr(count)} طلبات',
        style: StaffText.of(context).s(11.5, FontWeight.w600, AppColors.staffOnAccent),
        maxLines: 1,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريط التابات
// ---------------------------------------------------------------------------

/// شريط التابات التسعة: سكرول أفقي، والتاب المختار بخلفية برتقالية فاتحة
/// وخط سفلي برتقالي، والعدّاد جوه دايرة.
class _OrdersTabs extends StatelessWidget {
  const _OrdersTabs({
    required this.counts,
    required this.selected,
    required this.onSelect,
  });

  /// عدّاد كل تاب من نفس ليستة الكروت. null = لسه بيحمّل.
  final List<int>? counts;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final lateCount = counts == null ? 0 : counts![_lateTabIndex];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.staffQuiet,
        border: Border(bottom: BorderSide(color: AppColors.staffBorder)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < _tabLabels.length; i++) ...[
              if (i > 0) const _TabDivider(),
              _TabItem(
                label: _tabLabels[i],
                count: counts == null ? null : counts![i],
                active: i == selected,
                showLateDot: i == _lateTabIndex && lateCount > 0,
                onTap: () => onSelect(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// فاصل رفيع بين تابين.
class _TabDivider extends StatelessWidget {
  const _TabDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: AppSpace.x4,
      color: AppColors.staffHairline,
    );
  }
}

/// تاب واحد: العدّاد الأول وبعده الاسم، والنقطة الحمرا قبل العدّاد في «متأخر».
class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.count,
    required this.active,
    required this.showLateDot,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool active;
  final bool showLateDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = active
        ? StaffText.of(context).tabActive.copyWith(fontWeight: FontWeight.w700)
        : StaffText.of(context).tab.copyWith(fontWeight: FontWeight.w500);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.x3,
          vertical: AppSpace.x2,
        ),
        decoration: BoxDecoration(
          color: active ? AppColors.staffBadgeOrangeFill : null,
          borderRadius: const BorderRadiusDirectional.vertical(
            top: Radius.circular(StaffMetrics.radiusChip),
          ),
          border: Border(
            bottom: BorderSide(
              color: active ? AppColors.staffCta : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          children: [
            if (showLateDot) ...[
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.staffBadText,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpace.x1),
            ],
            if (count != null) ...[
              _TabCountBadge(count: count!, active: active),
              const SizedBox(width: AppSpace.x1 + 2),
            ],
            Text(label, style: labelStyle, maxLines: 1),
          ],
        ),
      ),
    );
  }
}

/// عدّاد التاب: دايرة ١٨.
class _TabCountBadge extends StatelessWidget {
  const _TabCountBadge({required this.count, required this.active});

  final int count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? AppColors.staffCta : AppColors.staffQuiet,
        shape: BoxShape.circle,
      ),
      child: Text(
        formatNumberAr(count),
        style: StaffText.of(context).countBold.copyWith(
          fontSize: context.sizes.f(10.5),
          color: active ? AppColors.staffOnAccent : AppColors.staffLabel,
        ),
        maxLines: 1,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// عنوان القسم
// ---------------------------------------------------------------------------

/// نقطة + اسم القسم + عدّاد + خط رفيع بياخد باقي السطر.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.staffPlaceholderIcon,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpace.x2),
        Text(title, style: StaffText.of(context).sectionTitle, maxLines: 1),
        const SizedBox(width: AppSpace.x2),
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 7,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.staffQuiet,
            borderRadius: BorderRadius.circular(AppRadius.chip),
          ),
          child: Text(
            formatNumberAr(count),
            style: StaffText.of(context).s(11, FontWeight.w600, AppColors.staffLabel),
            maxLines: 1,
          ),
        ),
        const SizedBox(width: AppSpace.x3),
        const Expanded(
          child: Divider(
            height: 1,
            thickness: 1,
            color: AppColors.staffHairline,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// الكارت
// ---------------------------------------------------------------------------

/// كارت الطلب: شارة الحالة · الاسم · النوع ورقم الطلب + آخر حركة ·
/// شريط الفلوس · وبعده «المطلوب منك» أو السطر الهادي.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final EmployeeOrderRow order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final action = order.actionText;
    final quiet = order.quietLine;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(StaffMetrics.radiusCard),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _StatusBadge(order: order),
                    ),
                    const SizedBox(height: AppSpace.x2),
                    Text(
                      order.customerName.isEmpty ? '—' : order.customerName,
                      style: StaffText.of(context).cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _typeLine(order),
                            style: StaffText.of(context).s(
                              12,
                              FontWeight.w400,
                              AppColors.staffQuietText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                          ),
                        ),
                        const SizedBox(width: AppSpace.x3),
                        Flexible(
                          child: Text(
                            _lastMoveLine(order),
                            style: StaffText.of(context).s(
                              12,
                              FontWeight.w400,
                              AppColors.staffQuietText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x3),
                    _MoneyStrip(order: order),
                    if (action != null) ...[
                      const SizedBox(height: AppSpace.x2),
                      _ActionBar(text: action),
                    ] else if (quiet != null) ...[
                      const SizedBox(height: AppSpace.x2),
                      _QuietLine(text: quiet, done: order.isDone),
                    ],
                  ],
                ),
              ),
              // الخط البرتقالي على حرف الكارت = الطلب محتاج تصرّف منك.
              if (action != null)
                PositionedDirectional(
                  start: AppSpace.x1,
                  top: AppSpace.x2,
                  bottom: AppSpace.x2,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: AppColors.staffCta,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ستايل شارة الحالة: النص + تلات ألوان (خلفية / نص / نقطة).
class _BadgeStyle {
  const _BadgeStyle(this.label, this.fill, this.text, this.dot);

  final String label;
  final Color fill;
  final Color text;
  final Color dot;
}

/// ألوان الشارة من جدول الحالات (قسم ٩.٤).
_BadgeStyle _badgeOf(EmployeeOrderRow order) {
  if (order.isLate) {
    return const _BadgeStyle(
      'متأخر',
      AppColors.staffBadFill,
      AppColors.staffBadText,
      AppColors.staffBadText,
    );
  }
  switch (order.status) {
    case 'submitted':
    case 'in_review':
      return const _BadgeStyle(
        'جديد',
        AppColors.staffBadgeOrangeFill,
        AppColors.staffBadgeOrangeText,
        AppColors.staffCta,
      );
    case 'awaiting_customer':
    case 'quoted':
    case 'negotiating':
    case 'verification_requested':
      return const _BadgeStyle(
        'عرض سعر',
        AppColors.staffAmberFill,
        AppColors.staffAmberText,
        AppColors.staffAmberText,
      );
    case 'awaiting_contract':
    case 'contracted':
      return const _BadgeStyle(
        'متفق عليه',
        AppColors.staffOkFill,
        AppColors.staffOkText,
        AppColors.staffOkText,
      );
    case 'in_production':
      return const _BadgeStyle(
        'في التصنيع',
        AppColors.staffBadgeOrangeFill,
        AppColors.staffBadgeOrangeText,
        AppColors.staffBadgeOrangeText,
      );
    case 'ready_for_delivery':
      return const _BadgeStyle(
        'جاهز للتسليم',
        AppColors.staffOkFill,
        AppColors.staffOkText,
        AppColors.staffOkText,
      );
    case 'delivered':
      return const _BadgeStyle(
        'متسلم',
        AppColors.staffBlueChipFill,
        AppColors.staffBlueChipText,
        AppColors.staffBlueChipText,
      );
    default:
      return const _BadgeStyle(
        'خلصت',
        AppColors.staffQuiet,
        AppColors.staffLabel,
        AppColors.staffPlaceholderIcon,
      );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.order});

  final EmployeeOrderRow order;

  @override
  Widget build(BuildContext context) {
    final style = _badgeOf(order);
    return Container(
      height: 24,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.x2,
        vertical: AppSpace.x1,
      ),
      decoration: BoxDecoration(
        color: style.fill,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: style.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpace.x1),
          Text(
            style.label,
            style: StaffText.of(context).s(11, FontWeight.w600, style.text),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شريط الفلوس + سطر التصرّف + السطر الهادي
// ---------------------------------------------------------------------------

TextStyle _stripLabel(BuildContext context) =>
    StaffText.of(context).s(12, FontWeight.w400, AppColors.staffLabel);
TextStyle _stripQuiet(BuildContext context) =>
    StaffText.of(context).s(12, FontWeight.w400, AppColors.staffQuietText);
TextStyle _stripAmount(BuildContext context) =>
    StaffText.of(context).s(12, FontWeight.w700, AppColors.heading);

/// شريط الفلوس — بيتغير حسب المرحلة (قسم ٤ في البرومبت).
class _MoneyStrip extends StatelessWidget {
  const _MoneyStrip({required this.order});

  final EmployeeOrderRow order;

  @override
  Widget build(BuildContext context) {
    final phase = order.moneyPhase;
    final total = order.total;

    Widget start;
    Widget end;

    if (phase == 'budget') {
      // ميزانية العميل بس: مفيش أي مبلغ ولا «ج.م» على الكارت.
      final band = journeyBudgetAr(order.budgetBand);
      start = Text('ميزانية العميل', style: _stripLabel(context), maxLines: 1);
      end = _BandChip(text: band ?? '—');
    } else if (total == null) {
      start = Text('لسه من غير سعر', style: _stripQuiet(context), maxLines: 1);
      end = _amountLine(context, '—');
    } else if (phase == 'quote') {
      start = Text('لسه مفيش مدفوعات', style: _stripQuiet(context), maxLines: 1);
      end = _amountLine(context, formatEgpAr(total));
    } else {
      final remaining = total - order.paid;
      start = Wrap(
        spacing: AppSpace.x1 + 2,
        runSpacing: AppSpace.x1,
        children: [
          _MoneyChip(label: 'مدفوع', value: formatNumberAr(order.paid)),
          _MoneyChip(
            label: 'الباقي',
            value: remaining > 0 ? formatNumberAr(remaining) : '·',
          ),
        ],
      );
      end = _amountLine(context, formatEgpAr(total));
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      // Wrap + spaceBetween: الطرفين على سطر واحد لما يوسعوا،
      // ولو الشاشة ضيقة بينزل الطرف التاني سطر لوحده من غير ما يحصل overflow.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.x2,
        runSpacing: AppSpace.x1,
        children: [start, end],
      ),
    );
  }

  /// «الإجمالي <المبلغ>» — المبلغ جاي من formatEgpAr، يعني «ج.م» مرة واحدة.
  Widget _amountLine(BuildContext context, String amount) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: 'الإجمالي ', style: _stripLabel(context)),
          TextSpan(text: amount, style: _stripAmount(context)),
        ],
      ),
      textAlign: TextAlign.end,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// شيب ميزانية العميل: أقل تكلفة / متوسطة / أعلى جودة، أو «—».
class _BandChip extends StatelessWidget {
  const _BandChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffAccentChipFill,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(
        text,
        style: StaffText.of(context).s(11.5, FontWeight.w600, AppColors.primary),
        maxLines: 1,
      ),
    );
  }
}

/// شيب «مدفوع ١٨٬٦٠٠» / «الباقي ٢٧٬٩٠٠» — من غير «ج.م»،
/// لأن «ج.م» بتظهر مرة واحدة على الإجمالي في نفس الشريط.
class _MoneyChip extends StatelessWidget {
  const _MoneyChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.x2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: StaffText.of(context).s(11, FontWeight.w400, AppColors.staffLabel),
            maxLines: 1,
          ),
          const SizedBox(width: AppSpace.x1),
          Text(
            value,
            style: StaffText.of(context).s(11.5, FontWeight.w700, AppColors.heading),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

/// «المطلوب منك: …» — شريط برتقالي فاتح وسهم على الطرف التاني.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffBadgeOrangeFill,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'المطلوب منك: $text',
              style: StaffText.of(context).s(12, FontWeight.w700, AppColors.primary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
            ),
          ),
          const SizedBox(width: AppSpace.x1),
          // في RTL الأيقونة بتتعكس، فـ chevron_right هي اللي بتطلع سهم
          // على الطرف التاني زي التصميم.
          const Icon(
            Icons.chevron_right,
            size: 16,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

/// السطر الهادي لما مفيش تصرّف: أيقونة ١٣ + جملة واحدة.
class _QuietLine extends StatelessWidget {
  const _QuietLine({required this.text, required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: AppSpace.x2,
      ),
      decoration: BoxDecoration(
        color: AppColors.staffQuiet,
        borderRadius: BorderRadius.circular(StaffMetrics.radiusControl),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check : Icons.schedule,
            size: 13,
            color: AppColors.staffQuietText,
          ),
          const SizedBox(width: AppSpace.x1 + 2),
          Expanded(
            child: Text(
              text,
              style: StaffText.of(context).s(11.5, FontWeight.w400, AppColors.staffQuietText),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// نصوص صغيرة
// ---------------------------------------------------------------------------

/// «النوع · رقم الطلب ١٤٢» — الناقص بيظهر «—».
String _typeLine(EmployeeOrderRow order) {
  final category = order.categoryName.trim().isEmpty
      ? '—'
      : order.categoryName.trim();
  final number = order.orderNumber.trim().isEmpty
      ? '—'
      : toArabicDigits(order.orderNumber.trim());
  return '$category · رقم الطلب $number';
}

/// «آخر حركة: عرض السعر · أمس ١٢:١٤ م»
String _lastMoveLine(EmployeeOrderRow order) {
  final at = order.lastMoveAt;
  if (at == null) {
    final submitted = order.submittedAt;
    final when =
        submitted == null ? '—' : formatDateAr(submitted.toIso8601String());
    return 'آخر حركة: استلام الطلب · $when';
  }
  return 'آخر حركة: ${requestStatusAr(order.lastMoveStatus)} · ${_whenAr(at)}';
}

/// اليوم / أمس بالساعة، وأي يوم تاني بالتاريخ.
String _whenAr(DateTime at) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(at.year, at.month, at.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'اليوم ${formatTimeAr(at.toIso8601String())}';
  if (diff == 1) return 'أمس ${formatTimeAr(at.toIso8601String())}';
  return formatDateAr(at.toIso8601String());
}

// ---------------------------------------------------------------------------
// الكارت القديم — لسه مستخدم في employee_order_screens.dart، فبنحافظ عليه
// زي ما هو. التعديل الوحيد: «ج.م» كانت متكررة مرتين على الإجمالي،
// و formatEgpAr بترجّعها مرة واحدة.
// ---------------------------------------------------------------------------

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
                  child: Text(order.orderNumber, style: StaffText.of(context).tableCode),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.customerName,
                    style: StaffText.of(context).tableName,
                    overflow: TextOverflow.ellipsis,
                  ),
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
              '${order.categoryName} · ${order.areaText} · ${formatEgpAr(order.total)}',
              style: StaffText.of(context).cardBody,
            ),
            const SizedBox(height: 4),
            Text(
              'مدفوع ${formatEgpAr(order.paid)} · باقي ${formatEgpAr(order.remaining)}',
              style: StaffText.of(context).cardKey,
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

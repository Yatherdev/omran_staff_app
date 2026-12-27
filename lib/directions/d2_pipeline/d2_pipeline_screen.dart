// اتجاه ٢ — «مسار الطلبات»: الشاشة الرئيسية اللي بيبدأ منها الموظف.
//
// الشكل: شريط جانبي بأزرار منظّمة في مجموعات، وقدّامه مسار الطلب —
// ثماني حالات بعدد الطلبات في كل حالة وأقدم واحد فيها — وتحته المتأخر،
// وبعده عروض مستنية رد العميل وحجوزات مستنية تأكيد، وآخر حاجة مهام الورشة.
//
// كل رقم هنا مقروء من الشغل الحقيقي: `staff_board` (الطلبات والعروض
// والمدفوعات)، و`bookings` (الحجوزات)، و`staff_list_tasks` (المهام).
// مفيش رقم مكتوب بالإيد، ولو الداتا لسه ما وصلتش بنعرض صفر مش رقم مخترع.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_clock.dart';
import '../../core/formatters.dart';
import '../../core/theme/theme.dart';
import '../../presentation/staff/auth/staff_session.dart';
import '../../presentation/staff/employee/employee_repository.dart';
import '../../presentation/staff/manager/manager_followup_repository.dart';
import '../../presentation/staff/manager/manager_repository.dart';
import '../../presentation/staff/resources/resources_repository.dart';
import '../../presentation/staff/manager/manager_screens.dart';
import '../../presentation/staff/staff_data_display.dart';
import '../../presentation/staff/staff_labels.dart';
import '../../presentation/staff/staff_router.dart';
import '../../presentation/staff/auth/acting_role.dart';
import '../../presentation/staff/staff_scaffold.dart';
import '../d1_queue/manager_orders_screen.dart';
import '../d1_queue/d1_dashboard_screen.dart';
import '../d1_queue/d1_order_screen.dart';
import '../d1_queue/d1_production_orders_screen.dart';
import '../d1_queue/d1_production_tasks_screen.dart';
import '../d1_queue/d1_queue_screen.dart';
import '../d1_queue/employee_verification_screen.dart';
import '../d1_queue/employee_complaints_screen.dart';
import '../d1_queue/employee_conversations_screen.dart';
import '../d1_queue/employee_money_screen.dart';
import '../d1_queue/employee_notifications_screen.dart';
import '../d1_queue/employee_tasks_screen.dart';
import '../d1_queue/manager_audit_screen.dart';
import '../d1_queue/manager_bookings_screen.dart';
import '../d1_queue/manager_complaints_screen.dart';
import '../d1_queue/manager_conversations_screen.dart';
import '../d1_queue/manager_customers_screen.dart';
import '../d1_queue/manager_payments_screen.dart';
import '../d1_queue/manager_permissions_screen.dart';
import '../d1_queue/manager_production_screen.dart';
import '../d1_queue/manager_proofs_screen.dart';
import '../d1_queue/d1_quotes_list_screen.dart';
import '../d1_queue/manager_reports_screen.dart';
import '../d1_queue/manager_settings_screen.dart';
import '../d1_queue/manager_tasks_screen.dart';
import '../d1_queue/manager_team_screen.dart';
import '../d1_queue/manager_role_switch_screen.dart';
import '../d1_queue/workshop_inspections_screen.dart';
import '../d1_queue/resources_manufacturers_screen.dart';
import '../d1_queue/resources_materials_screen.dart';
import '../d1_queue/auth_account_screen.dart';
import '../d1_queue/d1_order_screen.dart';
import '../d1_queue/d1_tokens.dart';
import '../d1_queue/d1_production_order_screen.dart';
import 'd2_rail.dart';

/// حالات الطلب الثمانية كما هي في `request_status` — مش تخمين على الشغل.
const _stages = <({String label, Set<String> statuses})>[
  (label: 'جديد', statuses: {'submitted', 'new'}),
  (label: 'مراجعة', statuses: {'in_review'}),
  (label: 'تسعير', statuses: {'quoted', 'negotiating'}),
  (label: 'مستني العميل', statuses: {'awaiting_customer'}),
  (label: 'تحقق', statuses: {'verification_requested'}),
  (label: 'تعاقد', statuses: {'awaiting_contract', 'contracted'}),
  (label: 'تنفيذ', statuses: {'in_production'}),
  (label: 'تسليم', statuses: {'ready_for_delivery'}),
];

class D2PipelineScreen extends ConsumerStatefulWidget {
  const D2PipelineScreen({super.key, required this.session});

  final StaffSession session;

  @override
  ConsumerState<D2PipelineScreen> createState() => _D2PipelineScreenState();
}

class _D2PipelineScreenState extends ConsumerState<D2PipelineScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  StaffSession get session => widget.session;

  @override
  Widget build(BuildContext context) {
    final orders =
        ref.watch(employeeOrdersProvider).valueOrNull ??
        const <EmployeeOrder>[];
    final bookings =
        ref.watch(managerBookingsProvider).valueOrNull ??
        const <Map<String, dynamic>>[];
    final tasks =
        ref.watch(managerTasksProvider).valueOrNull ??
        const <Map<String, dynamic>>[];

    final proofs = ref.watch(managerProofsProvider).valueOrNull ??
        const <Map<String, dynamic>>[];
    final pendingProofs =
        proofs.where((p) => '${p['state']}' == 'under_review').length;
    final verify = orders
        .where((o) => o.status == 'verification_requested')
        .length;
    final inProduction = orders
        .where((o) => o.status == 'in_production')
        .length;
    final pendingBookings = bookings
        .where((b) => '${b['status']}' == 'requested')
        .length;

    final role = session.roles.isEmpty ? null : session.roles.first;
    // الدور اللي بيتفرّج دلوقتي: المالك لو بدّل دور بيشوف شاشة الدور التاني.
    final area = ref.watch(actingRoleProvider) ?? session.area;
    // المالك والإدارة والخبير والنجار: الرئيسية لوحة كروت حسب الدور،
    // مش مسار الطلبات. الموارد لسه على المسار لأن مفيش لها تصميم لوحة.
    final dashboardHome =
        area == 'manager' || area == 'production' || area == 'employee';
    final home = dashboardHome
        ? D1DashboardScreen(
            embedded: true,
            onOpenOrder: (id) => _open(
              context,
              area == 'production'
                  ? D1ProductionOrderScreen(orderId: id)
                  : D1OrderScreen(orderId: id),
            ),
          )
        : _body(context, orders, bookings, tasks);

    return LayoutBuilder(
      builder: (context, box) {
        // الموبايل: الشريط دراور بيتسحب من زرار في الهيدر، والمحتوى واخد
        // الشاشة كلها. التابلت: الشريط الثابت زي ما هو.
        final compact = box.maxWidth < 600;
        final wide = box.maxWidth >= 905;
        final rail = StaffRailV2(
          width: compact ? 300 : (wide ? 320 : 292),
          chrome: compact || !wide,
          userName: session.fullName,
          userRole: staffRoleAr(role),
          activeId: 'home',
          // سويتش الأدوار جوه الشريط — للمالك بس، وبيبان له دايماً حتى
          // وهو واقف جوه دور. القرار بأدواره الأساسية مش بصلاحيات الدور.
          onSwitchRole: session.isOwner
              ? () => _open(context, const D1ManagerRoleSwitchScreen())
              : null,
          // الدور اللي شغّال بيه: من الواجهة لو اتبدّل دلوقتي، وإلا من
          // الجلسة (الدور محفوظ في القاعدة وبيرجع مع الدخول).
          actingRoleLabel: switch (ref.watch(actingRoleProvider) ??
              session.actingRole) {
            null => '',
            final a => actingAreaLabel(a),
          },
          groups: _groups(
            context: context,
            // مفيش عدّاد بيعرض صفر: القسم اللي مافيهوش شغل بيبان من غير رقم.
            badges: {
              if (orders.isNotEmpty) 'orders': orders.length,
              if (verify > 0) 'verify': verify,
              if (tasks.isNotEmpty) 'tasks': tasks.length,
              if (pendingBookings > 0) 'bookings': pendingBookings,
              if (pendingProofs > 0) 'proofs': pendingProofs,
              if (inProduction > 0) 'production': inProduction,
            },
          ),
        );
        final appBar = StaffAppBar(
          title: 'الرئيسية',
          subtitle: '${session.fullName} · ${staffRoleAr(role)}',
          actions: compact
              ? [
                  StaffIconButton(
                    icon: Icons.menu,
                    semanticLabel: 'الأقسام',
                    onTap: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                ]
              : const [],
        );
        if (compact) {
          // المفتاح لازم يبقى على الـScaffold نفسه عشان openDrawer يشتغل.
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppColors.page,
            appBar: appBar,
            drawer: Drawer(
              width: 300,
              backgroundColor: AppColors.staffCard,
              child: SafeArea(child: rail),
            ),
            body: home,
          );
        }
        return StaffScaffold(
          appBar: appBar,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rail,
              Expanded(child: home),
            ],
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // الشريط
  // -------------------------------------------------------------------------
  List<StaffNavGroup> _groups({
    required BuildContext context,
    required Map<String, int> badges,
  }) {
    // الشريط بيتبني من الدور اللي إنت شغّال بيه فعلًا: لو المالك بدّل لدور
    // النجار، لازم يشوف شريط النجار مش شريط المدير. (قبل كده كان بياخد
    // session.area، فالصلاحيات بتتبدّل والشريط بيفضل زي ما هو.)
    final area = ref.watch(actingRoleProvider) ?? session.area;
    // الصلاحيات هي المصدر الوحيد: القاعدة بترجّع مفاتيح الدور اللي بتمثّله.
    final can = session.can;
    final isManager = area == 'manager';
    final isEmployee = area == 'employee';
    final isProduction = area == 'production';

    StaffNavEntry entry(
      String id,
      String label,
      IconData icon,
      Widget Function() screen,
    ) {
      return StaffNavEntry(
        id: id,
        label: label,
        icon: icon,
        badge: badges[id],
        onTap: () => _open(context, screen()),
      );
    }

    final groups = <StaffNavGroup>[
      StaffNavGroup('الشغل', [
        entry(
          'home',
          'الرئيسية',
          Icons.space_dashboard_outlined,
          () => D2PipelineScreen(session: session),
        ),
        if (isManager || isEmployee)
          entry(
            'today',
            'اليوم',
            Icons.today_outlined,
            () => isManager
                ? const ManagerDashboardScreen()
                : const D1NotificationsScreen(),
          ),
        if (can('view_all_orders') || can('view_own_queue'))
          entry('orders', 'الطلبات', Icons.receipt_long_outlined, () {
          if (isManager) return const D1ManagerOrdersScreen();
          if (isProduction) {
            return D1ProductionOrdersScreen(
              onOpen: (id) =>
                  _open(context, D1ProductionOrderScreen(orderId: id)),
            );
          }
          return D1QueueScreen(
            onOpenOrder: (id) => _open(context, D1OrderScreen(orderId: id)),
          );
        }),
        // كل العروض في مكان واحد: العرض كان بيتحفظ ومفيش طريق يرجّع له.
        if (can('issue_quote'))
          entry(
            'quotes',
            'عروض السعر',
            Icons.request_quote_outlined,
            () => const D1QuotesListScreen(),
          ),
        if (can('review_order'))
          entry(
            'verify',
            'طلبات التحقق',
            Icons.fact_check_outlined,
            () => const D1VerificationScreen(),
          ),
        if (isManager && can('view_all_orders'))
          entry(
            'followup',
            'المتابعة',
            Icons.follow_the_signs_outlined,
            () => const ManagerFollowUpHub(),
          ),
        if (can('confirm_booking') ||
            can('complete_booking') ||
            can('view_all_orders'))
          entry(
            'bookings',
            'الحجوزات',
            Icons.event_outlined,
            () => const D1ManagerBookingsScreen(),
          ),
        if (can('view_own_queue') || can('view_all_orders'))
          entry('tasks', 'المهام', Icons.checklist_outlined, () {
          if (isProduction) return const D1ProductionTasksScreen();
          if (isManager) return const D1ManagerTasksScreen();
          return const D1EmployeeTasksScreen();
        }),
      ]),
      StaffNavGroup('الورشة', [
        if (can('manage_production') || can('view_all_orders'))
          entry(
            'workshop',
            'حجوزات المعاينة',
            Icons.engineering_outlined,
            () => const WorkshopInspectionsScreen(),
          ),
        // الإنتاج بيتشاف بالقراءة كمان: المالك والإدارة والخبير بيدخلوا
        // يشوفوا المراحل، والنقل والتسجيل للنجار.
        if (can('manage_production') || can('view_all_orders'))
          entry(
            'production',
            'الإنتاج',
            Icons.carpenter_outlined,
            () => isProduction
                ? D1ProductionOrdersScreen(
                    onOpen: (id) =>
                        _open(context, D1ProductionOrderScreen(orderId: id)),
                  )
                : const D1ManagerProductionScreen(),
          ),
        if (can('manage_manufacturers'))
          entry(
            'manufacturers',
            'المصنّعين',
            Icons.factory_outlined,
            () => const D1ResourcesManufacturersScreen(),
          ),
        if (can('manage_catalog'))
          entry(
            'catalog',
            'الكتالوج',
            Icons.grid_view_outlined,
            () => const D1ResourcesMaterialsScreen(),
          ),
      ]),
      StaffNavGroup('الفلوس', [
        if (can('view_financials') || can('record_payment'))
          entry(
            'money',
            'الفلوس',
            Icons.payments_outlined,
            () => isManager
                ? const D1ManagerPaymentsScreen()
                : const D1EmployeeMoneyScreen(),
          ),
        // إثباتات الدفع في مكان واحد: كانت متفرقة جوه الطلبات وبتضيع.
        if (can('record_payment'))
          entry(
            'proofs',
            'إثباتات الدفع',
            Icons.receipt_long_outlined,
            () => const D1ManagerProofsScreen(),
          ),
        if (isManager && can('view_financials'))
          entry(
            'reports',
            'التقارير',
            Icons.bar_chart_outlined,
            () => const D1ManagerReportsScreen(),
          ),
      ]),
      StaffNavGroup('الناس', [
        if (isManager && can('view_all_customers'))
          entry(
            'customers',
            'العملاء',
            Icons.people_outline,
            () => const D1ManagerCustomersScreen(),
          ),
        if (can('view_all_orders') || can('handle_complaints'))
          entry(
            'chats',
            'المحادثات',
            Icons.forum_outlined,
            () => isManager
                ? const D1ManagerConversationsScreen()
                : const D1ConversationsScreen(),
          ),
        if (can('handle_complaints'))
          entry(
            'complaints',
            'الشكاوى',
            Icons.report_gmailerrorred_outlined,
            () => isManager
                ? const D1ManagerComplaintsScreen()
                : const D1ComplaintsScreen(),
          ),
        if (isManager && can('manage_staff'))
          entry(
            'team',
            'الفريق',
            Icons.badge_outlined,
            () => const D1ManagerTeamScreen(),
          ),
      ]),
      StaffNavGroup('النظام', [
        if (isManager)
          entry(
            'settings',
            'الإعدادات',
            Icons.settings_outlined,
            () => const D1ManagerSettingsScreen(),
          ),
        if (isManager && can('manage_staff'))
          entry(
            'permissions',
            'الصلاحيات',
            Icons.admin_panel_settings_outlined,
            () => const D1ManagerPermissionsScreen(),
          ),
        if (isManager)
          entry(
            'audit',
            'سجل الإجراءات',
            Icons.history,
            () => const D1ManagerAuditScreen(),
          ),
        entry(
          'account',
          'حسابي',
          Icons.person_outline,
          () => const D1AccountScreen(),
        ),
      ]),
    ];
    // الأقسام الفاضية مش بتظهر: دور مالوش صلاحية قسم، القسم نفسه مايبانش.
    return [for (final g in groups) if (g.entries.isNotEmpty) g];
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  /// الكارت بيودّي على شاشته: نفس الكارت في كل دور، والوجهة حسب الدور.
  void _openTarget(BuildContext context, String target) {
    final area = ref.read(actingRoleProvider) ?? session.area;
    final Widget? screen = switch (target) {
      'orders' => area == 'manager'
          ? const D1ManagerOrdersScreen()
          : area == 'production'
              ? D1ProductionOrdersScreen(
                  onOpen: (id) =>
                      _open(context, D1ProductionOrderScreen(orderId: id)),
                )
              : D1QueueScreen(
                  onOpenOrder: (id) =>
                      _open(context, D1OrderScreen(orderId: id)),
                ),
      'quotes' => area == 'manager'
          ? const D1ManagerOrdersScreen()
          : D1QueueScreen(
              onOpenOrder: (id) => _open(context, D1OrderScreen(orderId: id)),
            ),
      'bookings' => const D1ManagerBookingsScreen(),
      'tasks' => area == 'production'
          ? const D1ProductionTasksScreen()
          : area == 'manager'
              ? const D1ManagerTasksScreen()
              : const D1EmployeeTasksScreen(),
      'catalog' => const D1ResourcesMaterialsScreen(),
      'manufacturers' => const D1ResourcesManufacturersScreen(),
      _ => null,
    };
    if (screen != null) _open(context, screen);
  }

  // -------------------------------------------------------------------------
  // المحتوى
  // -------------------------------------------------------------------------
  Widget _body(
    BuildContext context,
    List<EmployeeOrder> orders,
    List<Map<String, dynamic>> bookings,
    List<Map<String, dynamic>> tasks,
  ) {
    final t = StaffText.of(context);
    final now = appNow();

    // الدور اللي الشاشة بتعرض له دلوقتي: دور التمثيل لو موجود، وإلا دورك.
    final area = ref.watch(actingRoleProvider) ?? session.area;
    final isResources = area == 'resources';

    final late = [
      for (final o in orders)
        if (o.isLate) o,
    ];
    final quotes = [
      for (final o in orders)
        if (o.status == 'quoted' || o.status == 'negotiating') o,
    ];
    final pending = [
      for (final b in bookings)
        if ('${b['status']}' == 'requested') b,
    ];
    final openTasks = [
      for (final task in tasks)
        if ('${task['status']}' != 'done' && '${task['status']}' != 'cancelled')
          task,
    ];
    final inProduction = [
      for (final o in orders)
        if (o.status == 'in_production') o,
    ];
    final catalog = isResources
        ? ref.watch(resourcesCatalogProvider).valueOrNull
        : null;
    final manufacturers = (catalog?['manufacturers'] as List?)?.length ?? 0;
    final materials = (catalog?['colors'] as List?)?.length ?? 0;

    // نفس عنوان الإدارة لكل الأدوار — الشكل واحد، والمحتوى هو اللي بيتغيّر.
    const title = 'مسار الطلبات';
    final subtitle = switch (area) {
      'employee' => '${formatNumberAr(orders.length)} طلب في شغلك',
      'production' => '${formatNumberAr(inProduction.length)} أمر في التنفيذ',
      'resources' => _catalogLine(materials, manufacturers),
      _ => '${formatNumberAr(orders.length)} طلب مفتوح',
    };

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 700;
        final pad = box.maxWidth >= 620 ? 24.0 : 20.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 24),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StaffSectionHeader(
                        title: title,
                        qualifier: subtitle,
                      ),
                    ),
                    Text('آخر تحديث ${_clockAr(now)}', style: _cap(t)),
                  ],
                ),
                const SizedBox(height: 8),
                // نفس تصميم الإدارة لكل الأدوار: نفس الكاردات ونفس الترتيب،
                // اللي بيتغيّر هو محتوى الكارد ووين بيودّي.
                if (!isResources) ...[
                  LayoutBuilder(
                    builder: (context, grid) {
                      final cols = grid.maxWidth >= 620 ? 4 : 2;
                      const gap = 8.0;
                      final w = (grid.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final stage in _stages)
                            SizedBox(
                              width: w,
                              child: _stageCard(
                                t,
                                stage,
                                orders,
                                onTap: () => _openTarget(context, 'orders'),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  if (late.isNotEmpty) ...[
                    _lateCard(t, late,
                        onTap: () => _openTarget(context, 'orders')),
                    const SizedBox(height: 14),
                  ],
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _quotesCard(t, quotes,
                              onTap: () => _openTarget(context, 'quotes')),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _bookingsCard(t, pending,
                              onTap: () => _openTarget(context, 'bookings')),
                        ),
                      ],
                    )
                  else ...[
                    _quotesCard(t, quotes,
                        onTap: () => _openTarget(context, 'quotes')),
                    const SizedBox(height: 8),
                    _bookingsCard(t, pending,
                        onTap: () => _openTarget(context, 'bookings')),
                  ],
                  const SizedBox(height: 14),
                ],
                if (isResources) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          t,
                          label: 'المصنّعين',
                          value: manufacturers,
                          hint: 'اللي بتشتري منهم',
                          onTap: () => _openTarget(context, 'manufacturers'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _statCard(
                          t,
                          label: 'الخامات',
                          value: materials,
                          hint: 'في الكتالوج',
                          onTap: () => _openTarget(context, 'catalog'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                if (openTasks.isNotEmpty)
                  _tasksCard(t, openTasks,
                      onTap: () => _openTarget(context, 'tasks')),
                if (isResources && manufacturers == 0 && materials == 0)
                  Text('الكتالوج فاضي — ابدأ بإضافة الخامات والمصنّعين.',
                      style: _cap(t)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// كارت رقم واحد — للموارد.
  Widget _statCard(
    StaffText t, {
    required String label,
    required int value,
    required String hint,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      height: 132,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.s(13.5, FontWeight.w600, AppColors.muted, height: 1.2)),
          const SizedBox(height: 8),
          Text(formatNumberAr(value),
              style: t.s(30, FontWeight.w700, AppColors.heading, height: 1.05)),
          const Spacer(),
          Text(hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _cap(t)),
        ],
      ),
      ),
    );
  }

  Widget _stageCard(
    StaffText t,
    ({String label, Set<String> statuses}) stage,
    List<EmployeeOrder> orders, {
    VoidCallback? onTap,
  }) {
    final matching = [
      for (final o in orders)
        if (stage.statuses.contains(o.status)) o,
    ];
    var oldest = 0;
    final now = appNow();
    for (final o in matching) {
      final days = now.difference(o.createdAt).inDays;
      if (days > oldest) oldest = days;
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
      height: 172,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.staffCard,
        border: Border.all(color: AppColors.staffBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            stage.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.s(13.5, FontWeight.w600, AppColors.muted, height: 1.2),
          ),
          const SizedBox(height: 8),
          Text(
            formatNumberAr(matching.length),
            style: t.s(34, FontWeight.w700, AppColors.heading, height: 1.05),
          ),
          const Spacer(),
          Container(height: 1, color: AppColors.staffGrid),
          const SizedBox(height: 9),
          SizedBox(
            height: 40,
            child: Text(
              matching.isEmpty ? 'مفيش طلبات' : _ageAr(oldest),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.s(12, FontWeight.w400, AppColors.muted, height: 1.3),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _lateCard(StaffText t, List<EmployeeOrder> late,
      {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: StaffCard(
      dense: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, size: 17, color: AppColors.error),
              const SizedBox(width: 8),
              Text(
                'متأخر',
                style: t.s(14, FontWeight.w700, AppColors.error, height: 1.2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${formatNumberAr(late.length)} طلبات عدّت ميعاد التسليم',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _cap(t),
                ),
              ),
            ],
          ),
          if (late.isNotEmpty) const SizedBox(height: 10),
          for (final order in late.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Text(order.orderNumber, style: t.tableCode),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.tableName,
                    ),
                  ),
                  Text(
                    order.daysLate > 0
                        ? 'متأخر ${formatNumberAr(order.daysLate)} يوم'
                        : 'متأخر',
                    style: t.s(
                      11,
                      FontWeight.w600,
                      AppColors.error,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      ),
    );
  }

  Widget _quotesCard(StaffText t, List<EmployeeOrder> quotes,
      {VoidCallback? onTap}) {
    return _listCard(
      t,
      onTap: onTap,
      title: 'عروض مستنية رد العميل',
      count: quotes.length,
      empty: 'مفيش عروض مستنية رد',
      rows: [
        for (final o in quotes.take(4))
          (o.orderNumber, o.customerName, o.total),
      ],
    );
  }

  Widget _bookingsCard(StaffText t, List<Map<String, dynamic>> pending,
      {VoidCallback? onTap}) {
    return _listCard(
      t,
      onTap: onTap,
      title: 'حجوزات مستنية تأكيد',
      count: pending.length,
      empty: 'مفيش حجوزات مستنية',
      rows: [
        for (final b in pending.take(4))
          (
            '${b['order_number'] ?? '—'}',
            '${b['customer_name'] ?? '—'}',
            _dateAr('${b['scheduled_at'] ?? ''}'),
          ),
      ],
    );
  }

  Widget _tasksCard(StaffText t, List<Map<String, dynamic>> tasks,
      {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: StaffCard(
      dense: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'مهام الورشة',
                style: t.s(
                  13.5,
                  FontWeight.w700,
                  AppColors.heading,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Text('${formatNumberAr(tasks.length)} مفتوحة', style: _cap(t)),
            ],
          ),
          if (tasks.isNotEmpty) const SizedBox(height: 10),
          if (tasks.isEmpty)
            Text('مفيش مهام مفتوحة', style: _cap(t))
          else
            for (final task in tasks.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.radio_button_unchecked,
                      size: 16,
                      color: AppColors.staffQuietText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${task['title'] ?? d1TaskTypeAr('${task['type'] ?? ''}')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.s(
                          12.5,
                          FontWeight.w400,
                          AppColors.heading,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if ('${task['order_number'] ?? ''}'.isNotEmpty)
                      Text('${task['order_number']}', style: t.tableCode),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: Text(
                        _dateAr('${task['due_at'] ?? ''}'),
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.start,
                        style: t.s(
                          11,
                          FontWeight.w600,
                          AppColors.muted,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
      ),
    );
  }

  Widget _listCard(
    StaffText t, {
    VoidCallback? onTap,
    required String title,
    required int count,
    required String empty,
    required List<(String, String, Object)> rows,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: StaffCard(
      dense: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                title,
                style: t.s(
                  13.5,
                  FontWeight.w700,
                  AppColors.heading,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatNumberAr(count),
                style: t.s(12, FontWeight.w600, AppColors.muted, height: 1.2),
              ),
            ],
          ),
          if (rows.isEmpty) ...[
            const SizedBox(height: 8),
            Text(empty, style: _cap(t)),
          ] else
            const SizedBox(height: 10),
          for (final (order, name, extra) in rows) ...[
            Row(
              children: [
                Text(order, style: t.tableCode),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.tableName,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 106,
                  child: extra is num
                      ? _money(t, extra, width: 106)
                      : Text(
                          '$extra',
                          maxLines: 1,
                          softWrap: false,
                          style: t.s(
                            11.5,
                            FontWeight.w600,
                            AppColors.muted,
                            height: 1.2,
                          ),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 9),
          ],
        ],
      ),
      ),
    );
  }
}

TextStyle _cap(StaffText t) =>
    t.s(11.5, FontWeight.w400, AppColors.muted, height: 1.2);

/// المبلغ: الرقم عريض والوحدة أصغر جنبه، ومحمي من القص بـFittedBox.
Widget _money(StaffText t, num amount, {double size = 14, double? width}) {
  final text = Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: formatNumberAr(amount),
          style: t.s(size, FontWeight.w700, AppColors.heading, height: 1.2),
        ),
        TextSpan(
          text: '\u00A0\u00A0ج.م',
          style: t.s(size - 2, FontWeight.w400, AppColors.muted, height: 1.2),
        ),
      ],
    ),
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.visible,
  );
  if (width == null) return text;
  return SizedBox(
    width: width,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: text,
    ),
  );
}

/// «أقدمه من كام يوم» بالعربي الصح.
String _ageAr(int days) {
  if (days <= 0) return 'أقدمه النهاردة';
  if (days == 1) return 'أقدمه من يوم';
  if (days == 2) return 'أقدمه من يومين';
  if (days <= 10) return 'أقدمه من ${formatNumberAr(days)} أيام';
  return 'أقدمه من ${formatNumberAr(days)} يوم';
}

/// الساعة بالأرقام العربية: ١١:٤٠.
String _clockAr(DateTime time) {
  final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final m = time.minute.toString().padLeft(2, '0');
  return '${formatNumberAr(h)}:${toArabicDigits(m)}';
}

/// التاريخ المختصر: النهاردة ٤ م · بكرة ١١ ص · ٢٨ ديسمبر.
String _dateAr(String raw) {
  if (raw.isEmpty) return '—';
  final at = DateTime.tryParse(raw)?.toLocal();
  if (at == null) return '—';
  final now = appNow();
  final day = DateTime(at.year, at.month, at.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = day.difference(today).inDays;
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final suffix = at.hour < 12 ? 'ص' : 'م';
  if (diff == 0) return 'النهاردة ${formatNumberAr(hour)} $suffix';
  if (diff == 1) return 'بكرة ${formatNumberAr(hour)} $suffix';
  if (diff == -1) return 'أمس ${formatNumberAr(hour)} $suffix';
  return '${formatNumberAr(at.day)}/${formatNumberAr(at.month)}';
}

/// سطر الكتالوج بالعربي الصح: خامة واحدة · خمتين · ٣ خامات · ١١ خامة.
String _catalogLine(int materials, int manufacturers) {
  String mat() {
    if (materials == 0) return 'مفيش خامات';
    if (materials == 1) return 'خامة واحدة';
    if (materials == 2) return 'خمتين';
    if (materials <= 10) return '${formatNumberAr(materials)} خامات';
    return '${formatNumberAr(materials)} خامة';
  }

  String mfr() {
    if (manufacturers == 0) return 'مفيش مصنّعين';
    if (manufacturers == 1) return 'مصنّع واحد';
    if (manufacturers == 2) return 'مصنّعين';
    if (manufacturers <= 10) return '${formatNumberAr(manufacturers)} مصنّعين';
    return '${formatNumberAr(manufacturers)} مصنّع';
  }

  return '${mat()} · ${mfr()}';
}

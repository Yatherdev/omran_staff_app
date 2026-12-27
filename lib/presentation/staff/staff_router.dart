import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/theme.dart';
import '../../data/auth_repository.dart';
import '../../directions/d1_queue/auth_account_screen.dart';
import '../../directions/d1_queue/d1_dashboard_screen.dart';
import '../../directions/d1_queue/d1_order_screen.dart';
import '../../directions/d1_queue/d1_production_notifications_screen.dart';
import '../../directions/d1_queue/d1_production_offline_screen.dart';
import '../../directions/d1_queue/d1_production_order_screen.dart';
import '../../directions/d1_queue/d1_production_tasks_screen.dart';
import '../../directions/d1_queue/d1_queue_screen.dart';
import '../../directions/d2_pipeline/d2_pipeline_screen.dart';
import '../../directions/d1_queue/manager_role_switch_screen.dart';
import '../../directions/d1_queue/d1_registrations_screen.dart';
import '../../directions/d1_queue/employee_complaints_screen.dart';
import '../../directions/d1_queue/employee_conversations_screen.dart';
import '../../directions/d1_queue/employee_money_screen.dart';
import '../../directions/d1_queue/employee_quote_builder_screen.dart';
import '../../directions/d1_queue/employee_notifications_screen.dart';
import '../../directions/d1_queue/employee_tasks_screen.dart';
import '../../directions/d1_queue/employee_verification_screen.dart';
import '../../directions/d1_queue/manager_audit_screen.dart';
import '../../directions/d1_queue/manager_bookings_calendar_screen.dart';
import '../../directions/d1_queue/manager_bookings_screen.dart';
import '../../directions/d1_queue/manager_complaints_screen.dart';
import '../../directions/d1_queue/manager_conversations_screen.dart';
import '../../directions/d1_queue/manager_create_staff_screen.dart';
import '../../directions/d1_queue/manager_customers_screen.dart';
import '../../directions/d1_queue/manager_delivered_screen.dart';
import '../../directions/d1_queue/manager_deliveries_screen.dart';
import '../../directions/d1_queue/manager_orders_screen.dart';
import '../../directions/d1_queue/manager_payments_screen.dart';
import '../../directions/d1_queue/manager_permissions_screen.dart';
import '../../directions/d1_queue/manager_production_screen.dart';
import '../../directions/d1_queue/manager_reports_screen.dart';
import '../../directions/d1_queue/manager_settings_screen.dart';
import '../../directions/d1_queue/manager_slot_settings_screen.dart';
import '../../directions/d1_queue/manager_tasks_screen.dart';
import '../../directions/d1_queue/manager_team_screen.dart';
import '../../directions/d1_queue/manager_warranties_screen.dart';
import '../../directions/d1_queue/resources_customer_view_screen.dart';
import '../../directions/d1_queue/resources_materials_screen.dart';
import '../../directions/d1_queue/manager_margins_screen.dart';
import '../../directions/d1_queue/manager_payments_by_method_screen.dart';
import '../../directions/d1_queue/manager_proofs_screen.dart';
import '../../directions/d1_queue/manager_refunds_screen.dart';
import '../../directions/d1_queue/manager_status_guide_screen.dart';
import 'auth/staff_account_screen.dart';
import 'auth/staff_login_screen.dart';
import 'auth/acting_role.dart';
import 'auth/staff_session.dart';
import 'auth/staff_system_screens.dart';
import 'manager/manager_more_repository.dart';
import 'employee/employee_comm_screens.dart';
import 'employee/employee_order_screens.dart';
import 'employee/employee_orders_screen.dart';
import 'employee/employee_tabs_screens.dart';
import 'employee/employee_verification_screen.dart';
import 'manager/manager_bookings_screens.dart';
import 'manager/manager_comms_screens.dart';
import 'manager/manager_delivery_screens.dart';
import 'manager/manager_hub_screens.dart';
import 'manager/manager_admin_screens.dart';
import 'manager/manager_customers_screen.dart';
import 'manager/manager_money_screens.dart';
import 'manager/manager_order_actions_screens.dart';
import 'manager/manager_payments_screens.dart';
import 'manager/manager_staff_account_screens.dart';
import 'manager/manager_team_screens.dart';
import 'manager/manager_production_screen.dart';
import 'manager/manager_screens.dart';
import 'production/production_misc_screens.dart';
import 'production/production_tasks_screen.dart';
import 'production/production_orders_screens.dart';
import 'resources/resources_customer_view_screen.dart';
import 'resources/resources_manufacturers_screens.dart';
import 'resources/resources_materials_screens.dart';
import 'staff_controls.dart';
import 'staff_data_display.dart';
import 'staff_gallery.dart';
import 'staff_scaffold.dart';
import 'staff_shell.dart';
import 'staff_splash.dart';

/// Phase-1 role home: the shell with the role's nav exists; each tab
/// body is filled by its phase (2 employee, 3 manager, 4 production,
/// 5 resources).
class StaffRoleHome extends ConsumerStatefulWidget {
  const StaffRoleHome({super.key, required this.session});
  final StaffSession session;

  static const labels = {
    'employee': ['الرئيسية', 'الطلبات', 'الفلوس', 'اليوم', 'المزيد'],
    'manager': ['اليوم', 'الطلبات', 'الفلوس', 'المتابعة', 'المزيد'],
    'production': ['الإنتاج', 'المهام', 'المزيد'],
    'resources': ['الكتالوج', 'المزيد'],
  };
  static const icons = {
    'employee': [
      Icons.assignment_outlined,
      Icons.event_note_outlined,
      Icons.payments_outlined,
      Icons.today_outlined,
      Icons.more_horiz,
    ],
    'manager': [
      Icons.today_outlined,            // اليوم
      Icons.assignment_outlined,       // الطلبات
      Icons.payments_outlined,         // الفلوس
      Icons.event_note_outlined,       // المتابعة
      Icons.more_horiz,                // المزيد
    ],
    'production': [
      Icons.precision_manufacturing_outlined,
      Icons.checklist_outlined,
      Icons.more_horiz,
    ],
    'resources': [
      Icons.inventory_2_outlined,
      Icons.factory_outlined,
      Icons.more_horiz,
    ],
  };

  @override
  ConsumerState<StaffRoleHome> createState() => _StaffRoleHomeState();
}

class _StaffRoleHomeState extends ConsumerState<StaffRoleHome> {
  /// المساحة اللي الشاشة بتبني عليها دلوقتي — بتتغيّر مع تبديل الدور.
  String _area = '';
  int _index = 0;

  /// التابات اللي اتفتحت مرة على الأقل. الـIndexedStack بيفضل حاططها عايشة،
  /// لكن اللي مفتحش بعد لسه مش موجود — عشان فتح التطبيق مايشغّلش بيانات
  /// خمس تابات مع بعض.
  final Set<int> _visited = {0};


  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  /// النسخة القديمة (شاشات `presentation/staff/**`).
  /// الرجوع للاتجاه القديم = سطر واحد: `return _legacyTabBody(session, index);`
  /// في أول `_tabBody`. الشاشات القديمة كلها لسه في الريبو وبتتجمّع عادي.
  // ignore: unused_element
  Widget _legacyTabBody(StaffSession session, int index) {
    switch (session.area) {
      case 'employee':
        return switch (index) {
          0 => const EmployeeOrdersScreen(),
          1 => const EmployeeNewOrdersScreen(),
          2 => const EmployeeMoneyScreen(), // «الفلوس»
          3 => const EmployeeNotificationsScreen(), // «اليوم»
          _ => const _LegacyEmployeeMoreHub(), // «المزيد»
        };
      case 'manager':
        return switch (index) {
          0 => const ManagerDashboardScreen(), // «اليوم» M-09
          1 => const ManagerOrdersScreen(), // «الطلبات» M-12
          2 => const ManagerPaymentsScreen(), // «الفلوس» M-27
          3 => const _LegacyManagerFollowUpHub(), // «المتابعة»
          _ => const _LegacyManagerMoreHub(), // «المزيد»
        };
      case 'production':
        return switch (index) {
          0 => const ProductionOrdersScreen(), // «الإنتاج» P-01
          1 => const ProductionTasksScreen(), // «المهام» — مهام حقيقية
          _ => const _LegacyProductionMoreHub(), // «المزيد»
        };
      case 'resources':
        return switch (index) {
          0 => const ResourcesMaterialsScreen(), // «الكتالوج» R-01
          1 => const ResourcesManufacturersScreen(), // «المصنّعين» R-06
          _ => const _LegacyResourcesMoreHub(), // «المزيد»
        };
      default:
        // منطقة مش معروفة: نفس شاشة «كلّم المسؤول» بتاعة `_tabBody`.
        return _tabBody(session, index);
    }
  }

  Widget _tabBody(StaffSession session, int index) {
    switch (session.area) {
      // الاتجاه ١: كل التابات على شاشات `lib/directions/`،
      // ما عدا «اليوم» عند المدير — الرئيسية قديمة بقرار أحمد.
      case 'employee':
        return switch (index) {
          0 => D1DashboardScreen(onOpenOrder: (id) => _push(
              context,
              D1OrderScreen(
                orderId: id,
                onOpenQuote: (orderId) =>
                    _push(context, D1QuoteBuilderScreen(orderId: orderId)),
              ))),
          1 => D1QueueScreen(
              onOpenOrder: (id) => _push(
                  context,
                  D1OrderScreen(
                    orderId: id,
                    // التسعير من الطابور كمان، مش من شاشة الطلب بس.
                    onOpenQuote: (orderId) => _push(
                        context, D1QuoteBuilderScreen(orderId: orderId)),
                  ))),
          2 => const D1EmployeeMoneyScreen(), // «الفلوس»
          3 => const D1NotificationsScreen(), // «اليوم»
          _ => const _EmployeeMoreHub(), // «المزيد»
        };
      case 'manager':
        return switch (index) {
          // المالك والإدارة: لوحة أرقام بس — من غير طوابير شغل.
          0 => D1DashboardScreen(onOpenOrder: (id) => _push(
              context,
              D1OrderScreen(
                orderId: id,
                onOpenQuote: (orderId) =>
                    _push(context, D1QuoteBuilderScreen(orderId: orderId)),
              ))),
          1 => const D1ManagerOrdersScreen(), // «الطلبات»
          2 => const D1ManagerPaymentsScreen(), // «الفلوس»
          3 => const ManagerFollowUpHub(), // «المتابعة»
          _ => const _ManagerMoreHub(), // «المزيد»
        };
      case 'production':
        return switch (index) {
          // النجار: كروته هو، وكل كارت بيفتح أمر التصنيع المفلتر بتاعه.
          0 => D1DashboardScreen(onOpenOrder: (id) => _push(
              context, D1ProductionOrderScreen(orderId: id))),
          1 => const D1ProductionTasksScreen(), // «المهام»
          _ => const _ProductionMoreHub(), // «المزيد»
        };
      case 'resources':
        return switch (index) {
          0 => const D1ResourcesMaterialsScreen(), // «الكتالوج»
          _ => const _ResourcesMoreHub(), // «المزيد»
        };
      default:
        return StaffScaffold(
          appBar: StaffAppBar(title: 'الحساب', onClose: () {}),
          body: StaffBody(children: [
            const StaffNote(
              text: 'مش قادرين نعرف صلاحيتك في التطبيق. '
                  'سجّل خروج وادخل تاني، ولو المشكلة فضلت كلّم المسؤول.',
            ),
            const SizedBox(height: 12),
            StaffButton(
              label: 'تسجيل الخروج',
              onPressed: () => context.go('/auth/login'),
            ),
          ]),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    // موظف من غير دور معروف: مفيش تابات، وشاشة واحدة بتقول يكلّم المسؤول.
    if (widget.session.area.isEmpty) {
      return _tabBody(widget.session, 0);
    }
    // المدير بيختار من «المزيد» يعيش دور موظف: بنغيّر المساحة بس،
    // والجلسة والصلاحيات بتفضل جلسة المدير نفسه — فكل الأكشن مفتوح له.
    final acting = ref.watch(actingRoleProvider);
    final area = acting ?? widget.session.area;
    // لما المساحة تتغيّر (تبديل دور)، التاب المفتوح ومجموعة التابات
    // المزارة مش معناهم حاجة في المساحة الجديدة — التاب رقم ٣ عند المدير
    // مش موجود عند الورشة، فبنرجع لأول تاب ونفضّي المزارة.
    if (_area != area) {
      _area = area;
      _index = 0;
      _visited
        ..clear()
        ..add(0);
    }
    final session = area == widget.session.area
        ? widget.session
        : StaffSession(
            userId: widget.session.userId,
            fullName: widget.session.fullName,
            email: widget.session.email,
            employeeCode: widget.session.employeeCode,
            roles: widget.session.roles,
            area: area,
            phone: widget.session.phone,
            permissions: widget.session.permissions,
            permissionsLoaded: widget.session.permissionsLoaded,
          );
    final labels =
        StaffRoleHome.labels[session.area] ??
        StaffRoleHome.labels['employee']!;
    final icons =
        StaffRoleHome.icons[session.area] ??
        StaffRoleHome.icons['employee']!;
    return StaffShell(
      destinations: [
        for (var i = 0; i < labels.length; i++)
          StaffDestination(label: labels[i], icon: icons[i]),
      ],
      currentIndex: _index,
      onDestinationSelected: (i) => setState(() {
        _index = i;
        _visited.add(i);
      }),
      // التاب بيفضل عايش بعد ما يتفتح: الرجوع له مش بيعيد بناء الشاشة من
      // الأول، ومكان السكرول والفلتر بيفضلوا زي ما هم.
      child: Column(
        children: [
          // شريط ثابت بيقول إنك بتشوف التطبيق بدور تاني — مع مخرج بضغطة.
          if (acting != null) _ActingBanner(area: acting),
          Expanded(
            child: IndexedStack(
              index: _index,
              sizing: StackFit.expand,
              children: [
                for (var i = 0; i < labels.length; i++)
                  if (_visited.contains(i))
                    _tabBody(session, i)
                  else
                    const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// أثناء قراءة بوابة الموظف: نفس شاشة الإقلاع بالحرف، مش سبينر — عشان
/// الانتقال من شاشة النظام للتطبيق مايبانش.
class _SessionGateLoading extends StatelessWidget {
  const _SessionGateLoading();

  @override
  Widget build(BuildContext context) => const StaffSplash();
}

/// Shown when the staff gate fails or returns no session on /home —
/// never a blank screen.
class _SessionGateError extends ConsumerWidget {
  const _SessionGateError();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StaffScaffold(
      appBar: StaffAppBar(title: 'الحساب', onClose: () {}),
      body: StaffBody(
        children: [
          StaffNote(
            text: 'مش قادرين نتحقق من حساب الموظف. اتأكد من الاتصال وحاول تاني.',
          ),
          const SizedBox(height: 16),
          StaffButton(
            label: 'حاول تاني',
            onPressed: () => ref.invalidate(staffSessionProvider),
          ),
          const SizedBox(height: 10),
          Center(
            child: StaffButton(
              label: 'تسجيل الدخول',
              kind: StaffButtonKind.tertiary,
              onPressed: () => context.go('/auth/login'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reads the staff gate without letting a transient failure bounce the
/// user: true = active staff, false = definitively not staff, null =
/// unknown (network/RPC error — leave navigation alone).
Future<bool?> _trySession(Ref ref) async {
  try {
    return await ref
        .read(staffSessionProvider.future)
        .timeout(const Duration(seconds: 10))
        .then((s) => s != null);
  } catch (_) {
    return null;
  }
}

/// True when the settings switch the app to maintenance.
///
/// بيقرا من الكاش بس: مفيش أي نداء شبكة في مسار التنقل. التحديث بيحصل في
/// الخلفية عند فتح التطبيق وعند الرجوع له (main.dart)، وأي قراءة ناقصة
/// معناها «كمّل عادي» — مفيش قفل بالغلط.
bool _inMaintenance(Ref ref) =>
    ref.read(staffMaintenanceProvider).valueOrNull != null;

/// نسخة التطبيق اللي شغالة دلوقتي — بتتقري مرة واحدة.
final staffAppVersionProvider = FutureProvider<PackageInfo?>((ref) async {
  try {
    return await PackageInfo.fromPlatform();
  } catch (_) {
    return null;
  }
});

/// مقارنة نسختين زي «1.4.2».
int _compareVersions(String a, String b) {
  final pa = a.split('.').map((x) => int.tryParse(x) ?? 0).toList();
  final pb = b.split('.').map((x) => int.tryParse(x) ?? 0).toList();
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// True لو النسخة أقدم من الحد الأدنى في الإعدادات.
///
/// زي الصيانة: قراءة من الكاش بس، ومفيش انتظار. أي قراءة ناقصة أو مفتاح
/// ناقص معناه «كمّل عادي» — مفيش قفل بالغلط.
bool _inForceUpdate(Ref ref) {
  final info = ref.read(staffAppVersionProvider).valueOrNull;
  final cfg = ref.read(appConfigProvider).valueOrNull;
  if (info == null || cfg == null) return false;
  String valueOf(String key) {
    final v = cfg[key];
    if (v == null) return '';
    if (v is Map) return (v['value'] ?? '').toString();
    return v.toString();
  }

  final minBuild = int.tryParse(valueOf('min_staff_app_build').trim());
  final build = int.tryParse(info.buildNumber.trim());
  if (minBuild != null && build != null) return build < minBuild;

  final minVersion = valueOf('min_staff_app_version').trim();
  if (minVersion.isNotEmpty) {
    return _compareVersions(info.version, minVersion) < 0;
  }
  return false;
}

/// GoRouter for the staff app: auth gate on my_app_kind + staff_members.
final staffRouterProvider = Provider<GoRouter>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  var loggedIn = authRepo.isSignedIn;
  final notifier = ValueNotifier(0);
  final sub = authRepo.authStates.listen((_) {
    loggedIn = authRepo.isSignedIn;
    notifier.value++;
  });
  ref.onDispose(() {
    sub.cancel();
    notifier.dispose();
  });

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: (context, state) async {
      final loc = state.matchedLocation;
      final onAuth = loc.startsWith('/auth/');
      final publicScreens =
          loc == '/maintenance' ||
          loc == '/force-update' ||
          loc == '/gallery';

      if (!publicScreens && _inForceUpdate(ref)) return '/force-update';
      if (!publicScreens && _inMaintenance(ref)) return '/maintenance';
      if (!loggedIn && !onAuth && !publicScreens) return '/auth/login';
      if (loggedIn && onAuth) {
        final session = await _trySession(ref);
        if (session == true) return '/home';
        return null; // not staff: stay on login (M-04 state)
      }
      // Every protected route requires an active staff session —
      // not just /home, so /account etc. can't be reached signed-out
      // or as a customer.
      if (loggedIn && !onAuth && !publicScreens) {
        final session = await _trySession(ref);
        if (session == false) return '/auth/login';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/home'),
      GoRoute(
        path: '/home',
        builder: (_, __) {
          final sessionAsync = ref.watch(staffSessionProvider);
          return sessionAsync.when(
            // الاتجاه المعتمد (٢): مسار الطلبات بشريط جانبي بأزرار منظّمة.
            // الرجوع للشل القديم = سطر واحد: `StaffRoleHome(session: session)`.
            data: (session) => session == null
                ? const _SessionGateError()
                : D2PipelineScreen(session: session),
            loading: () => const _SessionGateLoading(),
            error: (_, __) => const _SessionGateError(),
          );
        },
      ),
      GoRoute(
        path: '/auth/login',
        builder: (_, __) => const StaffLoginScreen(),
      ),
      GoRoute(
        path: '/maintenance',
        builder: (_, __) => const StaffMaintenanceScreen(),
      ),
      GoRoute(
        path: '/force-update',
        builder: (_, __) => const StaffForceUpdateScreen(),
      ),
      GoRoute(
        path: '/account',
        builder: (_, __) => const StaffAccountScreen(),
      ),
      GoRoute(
        path: '/gallery',
        builder: (_, __) => const StaffGalleryScreen(),
      ),
    ],
  );
});

/// Employee «المزيد» — conversations, complaints, account.
// ─────────────────────────────────────────────────────────────────────────
// نسخ قديمة من الـhubs (شاشات `presentation/staff/**`) — متجمّعة وبتتستورد
// بس مش مستخدمة. للرجوع: بدّل سطر واحد في `_tabBody`.
// ─────────────────────────────────────────────────────────────────────────

class _EmployeeMoreHub extends StatelessWidget {
  const _EmployeeMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'المحادثات والشكاوى والحساب',
      items: [
        StaffHubItem(
          label: 'المهام',
          subtitle: 'طلبات ودفعات ورسائل محتاجة إجراء',
          screen: const D1EmployeeTasksScreen(),
        ),
        StaffHubItem(
          label: 'طلبات التحقق',
          subtitle: 'عروض سعر مستنية مراجعة',
          screen: const D1VerificationScreen(),
        ),
        StaffHubItem(
          label: 'الحجوزات',
          subtitle: 'المعاينات والقياسات المستنية تأكيد',
          screen: const D1ManagerBookingsScreen(),
        ),
        StaffHubItem(
          label: 'المحادثات',
          subtitle: 'محادثات طلباتك مع العملاء',
          screen: const D1ConversationsScreen(),
        ),
        StaffHubItem(
          label: 'الشكاوى',
          subtitle: 'شكاوى العملاء',
          screen: const D1ComplaintsScreen(),
        ),
        StaffHubItem(
          label: 'المسجلين',
          subtitle: 'كل عميل عمل حساب وموعد تسجيله',
          roles: ['owner', 'management', 'expert'],
          screen: const D1RegistrationsScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const D1AccountScreen(),
        ),
      ],
    );
  }
}

/// «المتابعة» hub — production, bookings, conversations, complaints,
/// deliveries, warranties, refunds, margins (M-31..M-48).
class ManagerFollowUpHub extends StatelessWidget {
  const ManagerFollowUpHub({super.key});

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المتابعة',
      subtitle: 'الإنتاج والحجوزات والمتابعة',
      items: [
        StaffHubItem(
          label: 'المهام',
          subtitle: 'طلبات ودفعات ورسائل محتاجة إجراء',
          screen: const D1ManagerTasksScreen(),
        ),
        StaffHubItem(
          label: 'الإنتاج',
          subtitle: 'أوامر التصنيع المفتوحة',
          screen: const D1ManagerProductionScreen(),
        ),
        StaffHubItem(
          label: 'إعدادات المواعيد',
          subtitle: 'مواعيد الحجز المتاحة للعملاء',
          screen: const D1ManagerSlotSettingsScreen(),
        ),
        StaffHubItem(
          label: 'الحجوزات',
          subtitle: 'المعاينات والقياسات والتسليم',
          screen: const D1ManagerBookingsScreen(),
        ),
        StaffHubItem(
          label: 'تقويم الورشة',
          subtitle: 'مواعيد الشهر على التقويم',
          screen: const D1ManagerBookingsCalendarScreen(),
        ),
        StaffHubItem(
          label: 'المحادثات',
          subtitle: 'محادثات الطلبات مع العملاء',
          screen: const D1ManagerConversationsScreen(),
        ),
        StaffHubItem(
          label: 'الشكاوى',
          subtitle: 'شكاوى العملاء',
          screen: const D1ManagerComplaintsScreen(),
        ),
        StaffHubItem(
          label: 'طلبات فيها باقي',
          subtitle: 'تسليمات مستنية مراجعتك',
          screen: const D1ManagerDeliveriesScreen(),
        ),
        StaffHubItem(
          label: 'تم التسليم',
          subtitle: 'سجل التسليمات',
          screen: const D1ManagerDeliveredScreen(),
        ),
        StaffHubItem(
          label: 'الضمانات',
          subtitle: 'الضمانات السارية',
          screen: const D1ManagerWarrantiesScreen(),
        ),
        StaffHubItem(
          label: 'سجل إثباتات الدفع',
          subtitle: 'كل التحويلات اللي العميل بعتها',
          screen: const D1ManagerProofsScreen(),
        ),
        StaffHubItem(
          label: 'الدفع حسب الوسيلة',
          subtitle: 'تحصيل كل وسيلة دفع',
          screen: const D1ManagerPaymentsByMethodScreen(),
        ),
        StaffHubItem(
          label: 'الاستردادات',
          subtitle: 'استردادات المدفوعات',
          screen: const D1ManagerRefundsScreen(),
        ),
        StaffHubItem(
          label: 'دليل الحالات',
          subtitle: 'كل حالة معناها وإجراءها',
          screen: const D1ManagerStatusGuideScreen(),
        ),
        StaffHubItem(
          permission: 'view_margin',
          label: 'الهوامش',
          subtitle: 'هامش كل طلب',
          screen: const D1ManagerMarginsScreen(),
        ),
      ],
    );
  }
}

/// «المزيد» hub — customers, team, permissions, settings, reports,
/// audit (M-49..M-61).
class _ManagerMoreHub extends StatelessWidget {
  const _ManagerMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'العملاء والفريق والإعدادات والتقارير',
      items: [
        StaffHubItem(
          label: 'تبديل الدور',
          subtitle: 'عيش دور أي موظف بالكامل من غير ما تسجّل خروج',
          permission: 'manage_staff',
          screen: const D1ManagerRoleSwitchScreen(),
        ),
        StaffHubItem(
          label: 'العملاء',
          subtitle: 'كل عملاء التطبيق',
          permission: 'view_all_customers',
          screen: const D1ManagerCustomersScreen(),
        ),
        StaffHubItem(
          label: 'المسجلين',
          subtitle: 'كل عميل عمل حساب وموعد تسجيله',
          roles: ['owner', 'management', 'expert'],
          screen: const D1RegistrationsScreen(),
        ),
        StaffHubItem(
          label: 'إدارة الفريق',
          subtitle: 'الموظفين والأدوار',
          permission: 'manage_staff',
          screen: const D1ManagerTeamScreen(),
        ),
        StaffHubItem(
          label: 'موظف جديد',
          subtitle: 'إنشاء حساب موظف (المالك)',
          permission: 'manage_staff',
          screen: const D1ManagerCreateStaffScreen(),
        ),
        StaffHubItem(
          label: 'مصفوفة الصلاحيات',
          subtitle: 'صلاحيات كل دور',
          permission: 'manage_staff',
          screen: const D1ManagerPermissionsScreen(),
        ),
        StaffHubItem(
          label: 'الإعدادات',
          subtitle: 'إعدادات الشركة والشروط والتواصل',
          screen: const D1ManagerSettingsScreen(),
        ),
        StaffHubItem(
          label: 'التقارير',
          subtitle: 'الإيراد والتحصيل والهوامش',
          permission: 'view_financials',
          screen: const D1ManagerReportsScreen(),
        ),
        StaffHubItem(
          label: 'سجل الإجراءات',
          subtitle: 'audit log',
          screen: const D1ManagerAuditScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const D1AccountScreen(),
        ),
      ],
    );
  }
}

/// Production «المزيد» — offline queue + notifications entry.
class _ProductionMoreHub extends StatelessWidget {
  const _ProductionMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'الإشعارات والطابور',
      items: [
        StaffHubItem(
          label: 'الإشعارات',
          subtitle: 'إشعارات الأوامر',
          screen: const D1ProductionNotificationsScreen(),
        ),
        StaffHubItem(
          label: 'بدون اتصال',
          subtitle: 'طابور المراحل والصور',
          screen: const D1ProductionOfflineScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const D1AccountScreen(),
        ),
      ],
    );
  }
}

/// Resources «المزيد» — customer view preview.
class _ResourcesMoreHub extends StatelessWidget {
  const _ResourcesMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'معاينة العميل',
      items: [
        StaffHubItem(
          label: 'الكتالوج زي ما هيظهر للعميل',
          subtitle: 'الخامات اللي هتظهر في الكتالوج',
          screen: const D1ResourcesCustomerViewScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const D1AccountScreen(),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// نسخ قديمة من الـhubs (شاشات `presentation/staff/**`) — متجمّعة وبتتستورد
// بس مش مستخدمة. للرجوع: بدّل سطر واحد في `_tabBody`.
// ─────────────────────────────────────────────────────────────────────────

class _LegacyEmployeeMoreHub extends StatelessWidget {
  const _LegacyEmployeeMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'المحادثات والشكاوى والحساب',
      items: [
        StaffHubItem(
          label: 'المهام',
          subtitle: 'طلبات ودفعات ورسائل محتاجة إجراء',
          screen: const EmployeeTasksScreen(),
        ),
        StaffHubItem(
          label: 'طلبات التحقق',
          subtitle: 'عروض سعر مستنية مراجعة',
          screen: const EmployeeVerificationScreen(),
        ),
        StaffHubItem(
          label: 'الحجوزات',
          subtitle: 'المعاينات والقياسات المستنية تأكيد',
          screen: const ManagerBookingsScreen(),
        ),
        StaffHubItem(
          label: 'المحادثات',
          subtitle: 'محادثات طلباتك مع العملاء',
          screen: const EmployeeConversationsScreen(),
        ),
        StaffHubItem(
          label: 'الشكاوى',
          subtitle: 'شكاوى العملاء',
          screen: const EmployeeComplaintsScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const StaffAccountScreen(),
        ),
      ],
    );
  }
}

/// «المتابعة» hub — production, bookings, conversations, complaints,
/// deliveries, warranties, refunds, margins (M-31..M-48).
class _LegacyManagerFollowUpHub extends StatelessWidget {
  const _LegacyManagerFollowUpHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المتابعة',
      subtitle: 'الإنتاج والحجوزات والمتابعة',
      items: [
        StaffHubItem(
          label: 'المهام',
          subtitle: 'طلبات ودفعات ورسائل محتاجة إجراء',
          screen: const ManagerTasksScreen(),
        ),
        StaffHubItem(
          label: 'الإنتاج',
          subtitle: 'أوامر التصنيع المفتوحة',
          screen: const ManagerProductionScreen(),
        ),
        StaffHubItem(
          label: 'إعدادات المواعيد',
          subtitle: 'مواعيد الحجز المتاحة للعملاء',
          screen: const ManagerSlotSettingsScreen(),
        ),
        StaffHubItem(
          label: 'الحجوزات',
          subtitle: 'المعاينات والقياسات والتسليم',
          screen: const ManagerBookingsScreen(),
        ),
        StaffHubItem(
          label: 'تقويم الورشة',
          subtitle: 'مواعيد الشهر على التقويم',
          screen: const ManagerBookingsScreen(calendar: true),
        ),
        StaffHubItem(
          label: 'المحادثات',
          subtitle: 'محادثات الطلبات مع العملاء',
          screen: const ManagerConversationsScreen(),
        ),
        StaffHubItem(
          label: 'الشكاوى',
          subtitle: 'شكاوى العملاء',
          screen: const ManagerComplaintsScreen(),
        ),
        StaffHubItem(
          label: 'طلبات فيها باقي',
          subtitle: 'تسليمات مستنية مراجعتك',
          screen: const ManagerUnpaidDeliveriesScreen(),
        ),
        StaffHubItem(
          label: 'تم التسليم',
          subtitle: 'سجل التسليمات',
          screen: const ManagerDeliveredScreen(),
        ),
        StaffHubItem(
          label: 'الضمانات',
          subtitle: 'الضمانات السارية',
          screen: const ManagerWarrantiesScreen(),
        ),
        StaffHubItem(
          label: 'سجل إثباتات الدفع',
          subtitle: 'كل التحويلات اللي العميل بعتها',
          screen: const ManagerProofsLogScreen(),
        ),
        StaffHubItem(
          label: 'الدفع حسب الوسيلة',
          subtitle: 'تحصيل كل وسيلة دفع',
          screen: const ManagerPaymentsByMethodScreen(),
        ),
        StaffHubItem(
          label: 'الاستردادات',
          subtitle: 'استردادات المدفوعات',
          screen: const ManagerRefundsScreen(),
        ),
        StaffHubItem(
          label: 'دليل الحالات',
          subtitle: 'كل حالة معناها وإجراءها',
          screen: const ManagerStatusGuideScreen(),
        ),
        StaffHubItem(
          permission: 'view_margin',
          label: 'الهوامش',
          subtitle: 'هامش كل طلب',
          screen: const ManagerMarginsScreen(),
        ),
      ],
    );
  }
}

/// «المزيد» hub — customers, team, permissions, settings, reports,
/// audit (M-49..M-61).
class _LegacyManagerMoreHub extends StatelessWidget {
  const _LegacyManagerMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'العملاء والفريق والإعدادات والتقارير',
      items: [
        StaffHubItem(
          label: 'العملاء',
          subtitle: 'كل عملاء التطبيق',
          permission: 'view_all_customers',
          screen: const ManagerCustomersScreen(),
        ),
        StaffHubItem(
          label: 'إدارة الفريق',
          subtitle: 'الموظفين والأدوار',
          permission: 'manage_staff',
          screen: const ManagerTeamScreen(),
        ),
        StaffHubItem(
          label: 'موظف جديد',
          subtitle: 'إنشاء حساب موظف (المالك)',
          permission: 'manage_staff',
          screen: const ManagerCreateStaffScreen(),
        ),
        StaffHubItem(
          label: 'مصفوفة الصلاحيات',
          subtitle: 'صلاحيات كل دور',
          permission: 'manage_staff',
          screen: const ManagerPermissionsScreen(),
        ),
        StaffHubItem(
          label: 'الإعدادات',
          subtitle: 'إعدادات الشركة والشروط والتواصل',
          screen: const ManagerSettingsScreen(),
        ),
        StaffHubItem(
          label: 'التقارير',
          subtitle: 'الإيراد والتحصيل والهوامش',
          permission: 'view_financials',
          screen: const ManagerReportsScreen(),
        ),
        StaffHubItem(
          label: 'سجل الإجراءات',
          subtitle: 'audit log',
          screen: const ManagerAuditScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const StaffAccountScreen(),
        ),
      ],
    );
  }
}

/// Production «المزيد» — offline queue + notifications entry.
class _LegacyProductionMoreHub extends StatelessWidget {
  const _LegacyProductionMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'الإشعارات والطابور',
      items: [
        StaffHubItem(
          label: 'الإشعارات',
          subtitle: 'إشعارات الأوامر',
          screen: const ProductionNotificationsScreen(),
        ),
        StaffHubItem(
          label: 'بدون اتصال',
          subtitle: 'طابور المراحل والصور',
          screen: const ProductionOfflineScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const StaffAccountScreen(),
        ),
      ],
    );
  }
}

/// Resources «المزيد» — customer view preview.
class _LegacyResourcesMoreHub extends StatelessWidget {
  const _LegacyResourcesMoreHub();

  @override
  Widget build(BuildContext context) {
    return StaffHubScreen(
      title: 'المزيد',
      subtitle: 'معاينة العميل',
      items: [
        StaffHubItem(
          label: 'الكتالوج زي ما هيظهر للعميل',
          subtitle: 'الخامات اللي هتظهر في الكتالوج',
          screen: const ResourcesCustomerViewScreen(),
        ),
        StaffHubItem(
          label: 'الملف والحساب',
          subtitle: 'بياناتك وتسجيل الخروج',
          screen: const StaffAccountScreen(),
        ),
      ],
    );
  }
}

/// شريط «انت شايف التطبيق بدور…» فوق التابات، مع رجوع لدورك بضغطة.
class _ActingBanner extends ConsumerWidget {
  const _ActingBanner({required this.area});

  final String area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 6),
      child: Row(
        children: [
          const Icon(Icons.visibility_outlined, size: 16,
              color: AppColors.staffOnAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'بتشوف التطبيق كـ«${actingAreaLabel(area)}»',
              style: StaffText.of(context)
                  .s(12, FontWeight.w600, AppColors.staffOnAccent),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(actingRoleProvider.notifier).state = null,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.staffOnAccent,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: const Size(0, 28),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text('رجّع دوري',
                style: StaffText.of(context)
                    .s(12, FontWeight.w700, AppColors.staffOnAccent)),
          ),
        ],
      ),
    );
  }
}

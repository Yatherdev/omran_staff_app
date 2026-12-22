import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/theme/app_theme.dart' as token_theme;
import 'core/theme/responsive.dart';
import 'presentation/staff/auth/staff_system_screens.dart';
import 'presentation/staff/manager/manager_more_repository.dart';
import 'presentation/staff/staff_offline_queue.dart';
import 'presentation/staff/staff_router.dart';
import 'presentation/staff/staff_splash.dart';

/// Omran staff app — مدير / موظف / إنتاج / مسؤول الموارد.
/// Same Supabase project and migrations as the customer app; the
/// presentation layer is staff-specific per the spec.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.addObserver(_PendingWrites());
  // أول frame بيترسم على طول بشاشة الإقلاع، وSupabase بيكمّل في الخلفية.
  // قبل كده `await Supabase.initialize` كان بيحجز الشاشة كلها قبل أول رسم.
  runApp(const ProviderScope(child: _Boot()));
}

/// بيفتح التطبيق على شاشة الإقلاع، ويشغّل Supabase في نفس الوقت.
class _Boot extends StatefulWidget {
  const _Boot();

  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  late final Future<void> _ready = _initialize();

  Future<void> _initialize() async {
    if (!Env.isSupabaseConfigured) return;
    try {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        anonKey: Env.supabaseAnonKey,
      );
    } catch (error, stack) {
      // التطبيق بيفتح عادي؛ كل شاشة بتقول للموظف إن مفيش اتصال بدل شاشة سودة.
      debugPrint('Supabase init failed: $error\n$stack');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) =>
          snapshot.connectionState == ConnectionState.done
              ? const OmranStaffApp()
              : const StaffSplash(),
    );
  }
}

/// Retries the writes parked while the device was offline, as soon as the
/// app comes back to the foreground.
class _PendingWrites extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) StaffOfflineQueue.flush();
  }
}

class OmranStaffApp extends ConsumerStatefulWidget {
  const OmranStaffApp({super.key});

  @override
  ConsumerState<OmranStaffApp> createState() => _OmranStaffAppState();
}

class _OmranStaffAppState extends ConsumerState<OmranStaffApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // بوابة الصيانة والتحديث الإجباري بقت بتتقرا من الكاش في مسار التنقل،
    // فلازم حاجة تحمّلها: قراءة أولى في الخلفية مع فتح التطبيق.
    ref.read(staffMaintenanceProvider.future).ignore();
    ref.read(appConfigProvider.future).ignore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // تحديث في الخلفية عند الرجوع للتطبيق — مفيش انتظار في أي تنقل.
    ref.refresh(staffMaintenanceProvider.future).ignore();
    ref.refresh(appConfigProvider.future).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(staffRouterProvider);
    final sizes = Sizes.fromView(context);
    return MaterialApp.router(
      title: 'عمران — الموظفين',
      debugShowCheckedModeBanner: false,
      theme: token_theme.buildStaffTheme(sizes),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/boot_log.dart';
import 'core/env.dart';
import 'presentation/staff/staff_router.dart';
import 'presentation/theme/staff_type.dart';

/// Omran staff app — مدير / موظف / إنتاج / مسؤول الموارد.
/// Same Supabase project and migrations as the customer app; the
/// presentation layer is staff-specific per the spec.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bootLog('main: start');
  if (Env.isSupabaseConfigured) {
    bootLog('main: supabase init start');
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey,
    );
    bootLog('main: supabase init done');
  }
  debugPrint('MAIN: before runApp');
  bootLog('main: before runApp');
  runApp(const ProviderScope(child: OmranStaffApp()));
  debugPrint('MAIN: after runApp');
  bootLog('main: after runApp');
}

class OmranStaffApp extends ConsumerWidget {
  const OmranStaffApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint('APP: build start');
    bootLog('app: build start');
    final router = ref.watch(staffRouterProvider);
    debugPrint('APP: router obtained');
    bootLog('app: router obtained');
    return MaterialApp.router(
      title: 'عمران — الموظفين',
      debugShowCheckedModeBanner: false,
      theme: buildStaffTheme(),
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

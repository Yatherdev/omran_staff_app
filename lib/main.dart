import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/theme/app_theme.dart' as token_theme;
import 'core/theme/responsive.dart';
import 'presentation/staff/staff_router.dart';

/// Omran staff app — مدير / موظف / إنتاج / مسؤول الموارد.
/// Same Supabase project and migrations as the customer app; the
/// presentation layer is staff-specific per the spec.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Env.isSupabaseConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey,
    );
  }
  runApp(const ProviderScope(child: OmranStaffApp()));
}

class OmranStaffApp extends ConsumerWidget {
  const OmranStaffApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

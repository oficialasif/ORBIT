import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'core/localization/locale_provider.dart';
import 'features/onboarding/screens/startup_splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/services/cloudinary_service.dart';
import 'core/services/notification_service.dart';
import 'features/admin/screens/admin_dashboard_screen.dart' as import_admin;
import 'features/admin/screens/admin_login_screen.dart' as import_admin_login;

import 'package:flutter_web_plugins/url_strategy.dart'; // Import for web routing

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy(); // Enable Path URL Strategy
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  CloudinaryService.initialize();
  await NotificationService().initialize();
  
  final prefs = await SharedPreferences.getInstance();
  final seenGuidelines = prefs.getBool('seen_guidelines') ?? false;
  final savedLocale = AppLocales.fromCode(prefs.getString(AppLocales.prefKey));

  runApp(
    ProviderScope(
      overrides: [
        localeProvider.overrideWith(() => LocaleNotifier(savedLocale)),
      ],
      child: OrbitApp(seenGuidelines: seenGuidelines),
    ),
  );
}

class OrbitApp extends ConsumerWidget {
  final bool seenGuidelines;
  const OrbitApp({super.key, required this.seenGuidelines});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return MaterialApp(
      title: 'Orbit',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: locale,
      supportedLocales: AppLocales.supported,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: '/',
      routes: {
        '/': (context) => StartupSplashScreen(seenGuidelines: seenGuidelines),
        '/asif/login': (context) => const import_admin_login.AdminLoginScreen(),
        '/asif/dashboard': (context) => const import_admin.AdminDashboardScreen(),
      },
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: SmoothScrollBehavior(),
          child: child!,
        );
      },
    );
  }
}

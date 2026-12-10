import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/api_config.dart';
import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/facility_provider.dart';
import 'providers/report_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/mahasiswa/mahasiswa_shell.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadSavedBaseUrl();
  final settings = SettingsProvider();
  await settings.load();
  final apiClient = ApiClient();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(apiClient),
        ),
        ChangeNotifierProvider<ReportProvider>(
          create: (_) => ReportProvider(apiClient),
        ),
        ChangeNotifierProvider<FacilityProvider>(
          create: (_) => FacilityProvider(apiClient),
        ),
      ],
      child: const FixKampusApp(),
    ),
  );
}

class FixKampusApp extends StatelessWidget {
  const FixKampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final resolvedDark = settings.resolveDark(platformBrightness);
    AppColors.setDark(resolvedDark);

    return MaterialApp(
      title: 'FixKampus',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      themeAnimationDuration: Duration.zero,
      builder: (ctx, child) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        AppColors.setDark(isDark);
        final mq = MediaQuery.of(ctx);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(settings.fontScale)),
          child: _ThemeSyncHost(
            isDark: isDark,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/mahasiswa/home': (_) => const MahasiswaShell(),
        '/admin/dashboard': (_) => const AdminShell(),
      },
    );
  }
}

/// Ensures every active route/widget inside Navigator rebuilds cleanly
/// when AppColors brightness changes without resetting navigation state.
class _ThemeSyncHost extends StatefulWidget {
  final bool isDark;
  final Widget child;

  const _ThemeSyncHost({
    required this.isDark,
    required this.child,
  });

  @override
  State<_ThemeSyncHost> createState() => _ThemeSyncHostState();
}

class _ThemeSyncHostState extends State<_ThemeSyncHost> {
  void _rebuildSubtree(Element el) {
    el.markNeedsBuild();
    el.visitChildren(_rebuildSubtree);
  }

  @override
  void didUpdateWidget(covariant _ThemeSyncHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDark != widget.isDark) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        (context as Element).visitChildren(_rebuildSubtree);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_config.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/home_dashboard_screen.dart';
import 'screens/onboarding/splash_onboarding_screen.dart';
import 'services/api_client.dart';
import 'services/auth_state.dart';
import 'services/eblood_api.dart';
import 'services/fcm_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/locale_state.dart';
import 'services/offline_cache_service.dart';
import 'services/preferences_state.dart';
import 'theme/app_theme.dart';
import 'widgets/app_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient(baseUrl: AppConfig.apiBaseUrl);
  final cache = OfflineCacheService();
  final api = EBloodApi(client: apiClient, cache: cache);
  final authState = AuthState(apiClient: apiClient, api: api, cache: cache);
  final fcmService = FcmService(api);
  final firebaseAuthService = FirebaseAuthService(api);
  final localeState = LocaleState();
  final preferencesState = PreferencesState();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        Provider<OfflineCacheService>.value(value: cache),
        Provider<EBloodApi>.value(value: api),
        Provider<FirebaseAuthService>.value(value: firebaseAuthService),
        ChangeNotifierProvider<AuthState>.value(value: authState),
        ChangeNotifierProvider<FcmService>.value(value: fcmService),
        ChangeNotifierProvider<LocaleState>.value(value: localeState),
        ChangeNotifierProvider<PreferencesState>.value(value: preferencesState),
      ],
      child: const EBloodApp(),
    ),
  );
}

class EBloodApp extends StatefulWidget {
  const EBloodApp({super.key});

  @override
  State<EBloodApp> createState() => _EBloodAppState();
}

class _EBloodAppState extends State<EBloodApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final localeState = context.read<LocaleState>();
      final prefState = context.read<PreferencesState>();
      final authState = context.read<AuthState>();
      final api = context.read<EBloodApi>();

      await Future.wait([
        localeState.load(),
        prefState.loadLocal(),
        authState.initialize(),
      ]);

      if (authState.isAuthenticated) {
        prefState.syncFromServer(api);
        localeState.syncServerTranslations(api);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final localeState = context.watch<LocaleState>();
    final prefState = context.watch<PreferencesState>();

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(highContrast: prefState.highContrast),
      darkTheme: AppTheme.dark(highContrast: prefState.highContrast),
      themeMode: prefState.themeMode,
      locale: localeState.locale,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(prefState.fontScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final reduceMotion = context.watch<PreferencesState>().reduceMotion;

    final Widget screen;
    if (!auth.isInitialized) {
      screen = const Scaffold(
        key: ValueKey('boot_loading'),
        body: LogoLoadingWidget(message: 'Connecting to eBlood network...'),
      );
    } else if (!auth.seenOnboarding && !auth.isAuthenticated) {
      screen = SplashOnboardingScreen(
        key: const ValueKey('onboarding'),
        onFinish: () {},
      );
    } else if (!auth.isAuthenticated) {
      screen = const LoginScreen(key: ValueKey('login'));
    } else {
      screen = const HomeDashboardScreen(key: ValueKey('dashboard'));
    }

    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduceMotion ? 0 : 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: screen,
    );
  }
}

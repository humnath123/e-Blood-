import 'dart:async'; // For runZonedGuarded

import 'package:flutter/foundation.dart'; // For kReleaseMode and debugPrint
import 'package:flutter/material.dart'; // Material UI widgets
import 'package:provider/provider.dart'; // State management

// App configuration
import 'config/app_config.dart';
// Screens
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/home_dashboard_screen.dart';
import 'screens/onboarding/splash_onboarding_screen.dart';
// Services and app state
import 'services/api_client.dart';
import 'services/auth_state.dart';
import 'services/eblood_api.dart';
import 'services/fcm_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/locale_state.dart';
import 'services/offline_cache_service.dart';
import 'services/preferences_state.dart';
// Theme and shared widgets
import 'theme/app_theme.dart';
import 'widgets/app_widgets.dart';

/// Entry point of the app. Sets up error handling, then starts the app.
void main() {
  // Catches errors thrown by the Flutter framework (build, layout, paint)
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (kReleaseMode) {
      debugPrint('FlutterError: ${details.exceptionAsString()}');
      debugPrintStack(stackTrace: details.stack);
    }
  };

  // Catches uncaught async errors inside this zone
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized(); // Prepares Flutter bindings
      _startApp();
    },
    (error, stack) {
      debugPrint('Zoned error: $error');
      debugPrintStack(stackTrace: stack);
    },
  );
}

/// Creates the services and makes them available to the whole app.
void _startApp() {
  final apiClient = ApiClient(baseUrl: AppConfig.apiBaseUrl); // HTTP client
  final cache = OfflineCacheService(); // Offline data storage
  final api = EBloodApi(client: apiClient, cache: cache); // Backend API calls
  final authState = AuthState(
    apiClient: apiClient,
    api: api,
    cache: cache,
  ); // Login state
  final fcmService = FcmService(api); // Push notifications
  final firebaseAuthService = FirebaseAuthService(api); // Firebase login
  final localeState = LocaleState(); // Language
  final preferencesState =
      PreferencesState(); // Theme and accessibility settings

  runApp(
    MultiProvider(
      providers: [
        // Plain services (widgets don't rebuild when these are used)
        Provider<ApiClient>.value(value: apiClient),
        Provider<OfflineCacheService>.value(value: cache),
        Provider<EBloodApi>.value(value: api),
        Provider<FirebaseAuthService>.value(value: firebaseAuthService),
        // Notifiers (watching widgets rebuild when these change)
        ChangeNotifierProvider<AuthState>.value(value: authState),
        ChangeNotifierProvider<FcmService>.value(value: fcmService),
        ChangeNotifierProvider<LocaleState>.value(value: localeState),
        ChangeNotifierProvider<PreferencesState>.value(value: preferencesState),
      ],
      child: const EBloodApp(),
    ),
  );
}

/// Root widget of the app.
class EBloodApp extends StatefulWidget {
  const EBloodApp({super.key});

  @override
  State<EBloodApp> createState() => _EBloodAppState();
}

class _EBloodAppState extends State<EBloodApp> {
  @override
  void initState() {
    super.initState();
    // Runs once, after the first frame is drawn
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final localeState = context.read<LocaleState>();
      final prefState = context.read<PreferencesState>();
      final authState = context.read<AuthState>();
      final api = context.read<EBloodApi>();

      // Load language, settings and login session at the same time
      await Future.wait([
        localeState.load(),
        prefState.loadLocal(),
        authState.initialize(),
      ]);

      // If logged in, sync data from the server (not awaited)
      if (authState.isAuthenticated) {
        prefState.syncFromServer(api);
        localeState.syncServerTranslations(api);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when language or preferences change
    final localeState = context.watch<LocaleState>();
    final prefState = context.watch<PreferencesState>();

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false, // Hides the debug banner
      theme: AppTheme.light(highContrast: prefState.highContrast),
      darkTheme: AppTheme.dark(highContrast: prefState.highContrast),
      themeMode: prefState.themeMode, // Light, dark or system
      locale: localeState.locale,
      // Wraps every screen in the app
      builder: (context, child) {
        // Apply the user's chosen font size
        final media = MediaQuery.of(context);
        final wrapped = MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(prefState.fontScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
        if (!kReleaseMode)
          return wrapped; // Keep default error screen in development
        // Friendly error screen for release builds
        ErrorWidget.builder = (details) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    'Something went wrong',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'The app could not complete this view.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      // Go back to the first screen
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        );
        return wrapped;
      },
      home: const _RootGate(), // Decides which screen to show first
    );
  }
}

/// Chooses the screen based on the login state.
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final reduceMotion = context.watch<PreferencesState>().reduceMotion;

    final Widget screen;
    if (!auth.isInitialized) {
      // Still loading
      screen = const Scaffold(
        key: ValueKey('boot_loading'),
        body: LogoLoadingWidget(message: 'Connecting to eBlood network...'),
      );
    } else if (!auth.seenOnboarding && !auth.isAuthenticated) {
      // First-time user
      screen = SplashOnboardingScreen(
        key: const ValueKey('onboarding'),
        onFinish: () {},
      );
    } else if (!auth.isAuthenticated) {
      // Not logged in
      screen = const LoginScreen(key: ValueKey('login'));
    } else {
      // Logged in
      screen = const HomeDashboardScreen(key: ValueKey('dashboard'));
    }

    // Fade and scale animation when the screen changes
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

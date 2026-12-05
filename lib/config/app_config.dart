import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String appName = 'e-Blood';
  static const String tagline = 'Connecting Donors. Saving Lives.';

  // Override via --dart-define=API_BASE_URL=https://your-backend.example/api
  // or pass --dart-define=USE_PROD=true / USE_LOCAL=true.
  static const String productionApiUrl =
      'https://backend-9x7p.onrender.com/api';
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const bool _useProd = bool.fromEnvironment(
    'USE_PROD',
    defaultValue: false,
  );
  static const bool _useLocal = bool.fromEnvironment(
    'USE_LOCAL',
    defaultValue: false,
  );

  static String? _runtimeOverrideUrl;

  static String get localApiUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3001/api';
    }
    return 'http://localhost:3001/api';
  }

  static String get defaultLocalApiUrl => localApiUrl;

  static void setRuntimeApiUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      _runtimeOverrideUrl = null;
      return;
    }
    final clean = url.trim().replaceAll(RegExp(r'/$'), '');
    _runtimeOverrideUrl = clean.endsWith('/api') ? clean : '$clean/api';
  }

  static String? get runtimeOverrideUrl => _runtimeOverrideUrl;

  static bool get isUsingProduction => apiBaseUrl == productionApiUrl;

  static String get apiBaseUrl {
    if (_runtimeOverrideUrl != null && _runtimeOverrideUrl!.isNotEmpty) {
      return _runtimeOverrideUrl!;
    }
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }
    if (_useProd || (kReleaseMode && !_useLocal)) {
      return productionApiUrl;
    }
    return localApiUrl;
  }

  static String get serverRootUrl {
    final base = apiBaseUrl;
    if (base.endsWith('/api')) {
      return base.substring(0, base.length - 4);
    }
    return base;
  }

  static const Duration requestTimeout = Duration(seconds: 45);
  static const int donationIntervalDays = 90;

  static const List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  static const List<String> bloodComponents = [
    'Whole Blood',
    'PRBC',
    'Platelets',
    'FFP',
  ];
}

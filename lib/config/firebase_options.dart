import 'package:flutter/foundation.dart';

/// Firebase project configuration placeholders.
/// Replace with values from `flutterfire configure` when enabling Firebase SDKs.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String databaseUrl =
      String.fromEnvironment('FIREBASE_DATABASE_URL');

  static bool get isConfigured => apiKey.isNotEmpty && projectId.isNotEmpty;

  static Map<String, String> get currentPlatformConfig {
    return {
      'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      'apiKey': apiKey,
      'appId': appId,
      'messagingSenderId': messagingSenderId,
      'projectId': projectId,
      'databaseUrl': databaseUrl,
    };
  }
}

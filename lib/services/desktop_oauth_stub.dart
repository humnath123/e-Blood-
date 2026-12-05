import 'dart:async';

class DesktopOAuthBridge {
  DesktopOAuthBridge._();

  static Future<String?> waitForIdToken({
    Duration timeout = const Duration(minutes: 2),
  }) async {
    return null;
  }

  static bool get isSupported => false;
}

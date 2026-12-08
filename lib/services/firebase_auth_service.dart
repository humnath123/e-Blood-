import '../config/firebase_options.dart';
import 'desktop_oauth_stub.dart'
    if (dart.library.io) 'desktop_oauth_io.dart';
import 'eblood_api.dart';

class FirebaseAuthService {
  final EBloodApi api;

  FirebaseAuthService(this.api);

  bool get isConfigured => DefaultFirebaseOptions.isConfigured;

  bool get isDesktopBridgeAvailable => DesktopOAuthBridge.isSupported;

  /// Sends a Firebase ID token to POST /api/auth/google-login.
  Future<Map<String, dynamic>> signInWithFirebaseIdToken({
    required String idToken,
    String role = 'CUSTOMER',
  }) async {
    return api.googleLogin(idToken: idToken, role: role);
  }

  Future<String?> listenForDesktopLoopbackToken() {
    return DesktopOAuthBridge.waitForIdToken();
  }
}

import 'dart:async';
import 'dart:io';

class DesktopOAuthBridge {
  DesktopOAuthBridge._();

  static bool get isSupported =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  /// Starts a local loopback HTTP listener on localhost to capture an OAuth
  /// callback parameter (`id_token` or `token`) from a browser redirect.
  static Future<String?> waitForIdToken({
    Duration timeout = const Duration(minutes: 2),
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final completer = Completer<String?>();
    Timer? timer;

    timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      server.close(force: true);
    });

    server.listen((HttpRequest request) async {
      final token = request.uri.queryParameters['id_token'] ??
          request.uri.queryParameters['token'];
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.html;
      request.response.write(
        '<html><body style="font-family:sans-serif;text-align:center;padding:40px">'
        '<h2>e-Blood Sign-In Complete</h2>'
        '<p>You may close this tab and return to the app.</p>'
        '</body></html>',
      );
      await request.response.close();

      if (!completer.isCompleted) {
        completer.complete(token);
      }
      timer?.cancel();
      await server.close(force: true);
    });

    return completer.future;
  }
}

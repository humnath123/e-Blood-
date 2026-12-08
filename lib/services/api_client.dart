import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/app_models.dart';

typedef TokenRefreshCallback = Future<String?> Function();

class ApiClient {
  String baseUrl;
  final http.Client _client;
  String? _accessToken;
  TokenRefreshCallback? onRefreshToken;

  /// Invoked when an authenticated request keeps failing with 401 after a
  /// refresh attempt. Used to clear the local session and return to Login.
  void Function()? onUnauthorized;
  bool _unauthorizedNotified = false;

  ApiClient({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(RegExp(r'/$'), ''),
        _client = client ?? http.Client();

  void setBaseUrl(String newBaseUrl) {
    baseUrl = newBaseUrl.replaceAll(RegExp(r'/$'), '');
  }

  String? get accessToken => _accessToken;

  void setAccessToken(String? token) {
    _accessToken = token;
    if (token != null && token.isNotEmpty) {
      _unauthorizedNotified = false;
    }
  }

  Map<String, String> _buildHeaders({bool includeAuth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (includeAuth && _accessToken != null && _accessToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, dynamic>? query]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$cleanPath');
    if (query == null || query.isEmpty) return uri;
    final filtered = <String, String>{};
    query.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        filtered[key] = value.toString();
      }
    });
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    bool auth = true,
  }) async {
    return _send(
      () => _client.get(
        _buildUri(path, query),
        headers: _buildHeaders(includeAuth: auth),
      ),
      allowRetry: auth,
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    return _send(
      () => _client.post(
        _buildUri(path),
        headers: _buildHeaders(includeAuth: auth),
        body: body != null ? jsonEncode(body) : null,
      ),
      allowRetry: auth,
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    return _send(
      () => _client.put(
        _buildUri(path),
        headers: _buildHeaders(includeAuth: auth),
        body: body != null ? jsonEncode(body) : null,
      ),
      allowRetry: auth,
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    return _send(
      () => _client.patch(
        _buildUri(path),
        headers: _buildHeaders(includeAuth: auth),
        body: body != null ? jsonEncode(body) : null,
      ),
      allowRetry: auth,
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Object? body,
    bool auth = true,
  }) async {
    return _send(
      () => _client.delete(
        _buildUri(path),
        headers: _buildHeaders(includeAuth: auth),
        body: body != null ? jsonEncode(body) : null,
      ),
      allowRetry: auth,
    );
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() requestFn, {
    required bool allowRetry,
  }) async {
    try {
      var response = await requestFn().timeout(AppConfig.requestTimeout);

      if (response.statusCode == 401 && allowRetry && onRefreshToken != null) {
        final newToken = await onRefreshToken!();
        if (newToken != null && newToken.isNotEmpty) {
          _accessToken = newToken;
          response = await requestFn().timeout(AppConfig.requestTimeout);
        }
      }

      // An authenticated request that still returns 401 means the session is
      // no longer valid (expired/invalid token, or token version bumped after a
      // credential change). Clear the session so the app returns to Login.
      if (response.statusCode == 401 && allowRetry && !_unauthorizedNotified) {
        _unauthorizedNotified = true;
        onUnauthorized?.call();
      }

      return _parseResponse(response);
    } on TimeoutException {
      throw ApiException(
        statusCode: 504,
        message: 'Request timed out. Please check your connection and retry.',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Unable to reach server: $e',
      );
    }
  }

  Map<String, dynamic> _parseResponse(http.Response response) {
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        } else {
          decoded = {'data': raw};
        }
      } catch (_) {
        decoded = {'message': response.body};
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final fieldErrors = <String, String>{};
    if (decoded['fieldErrors'] is Map) {
      (decoded['fieldErrors'] as Map).forEach((k, v) {
        fieldErrors[k.toString()] = v.toString();
      });
    } else if (decoded['details'] is List) {
      for (final item in decoded['details'] as List) {
        if (item is Map) {
          final key = (item['path'] ?? item['param'] ?? 'field').toString();
          fieldErrors[key] = (item['msg'] ?? item['message'] ?? '').toString();
        }
      }
    }

    String msg = (decoded['message'] ?? decoded['error'] ?? '').toString();
    if (msg.isEmpty) {
      switch (response.statusCode) {
        case 401:
          msg = 'Session expired. Please log in again.';
          break;
        case 403:
          msg = 'You do not have permission to perform this action.';
          break;
        case 404:
          msg = 'Requested resource not found.';
          break;
        case 409:
          msg = 'Conflict: this record already exists or cannot be modified.';
          break;
        case 410:
          msg = 'This resource has been revoked or removed.';
          break;
        case 429:
          msg = 'Too many requests. Please wait a moment before trying again.';
          break;
        default:
          msg = 'Server error (${response.statusCode}).';
      }
    }

    throw ApiException(
      statusCode: response.statusCode,
      message: msg,
      fieldErrors: fieldErrors,
    );
  }
}

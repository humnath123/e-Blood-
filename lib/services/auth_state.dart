import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/app_models.dart';
import 'api_client.dart';
import 'eblood_api.dart';
import 'offline_cache_service.dart';

class AuthState extends ChangeNotifier {
  static const String _accessKey = 'eblood_access_token';
  static const String _refreshKey = 'eblood_refresh_token';
  static const String _userKey = 'eblood_user_profile';
  static const String _onboardingKey = 'eblood_seen_onboarding';
  static const String _serverUrlKey = 'eblood_server_api_url';

  final ApiClient apiClient;
  final EBloodApi api;
  final OfflineCacheService cache;

  String? _accessToken;
  String? _refreshToken;
  UserProfile? _user;
  bool _initialized = false;
  bool _seenOnboarding = false;
  bool _busy = false;

  AuthState({
    required this.apiClient,
    required this.api,
    required this.cache,
  }) {
    apiClient.onRefreshToken = refreshSession;
    apiClient.onUnauthorized = handleSessionExpired;
  }

  bool get isInitialized => _initialized;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;
  bool get seenOnboarding => _seenOnboarding;
  bool get isBusy => _busy;
  String? get accessToken => _accessToken;
  UserProfile? get user => _user;
  String get role => _user?.role ?? 'CUSTOMER';

  String get currentApiBaseUrl => apiClient.baseUrl;
  bool get isProductionServer =>
      apiClient.baseUrl == AppConfig.productionApiUrl;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_serverUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      AppConfig.setRuntimeApiUrl(savedUrl);
      apiClient.setBaseUrl(AppConfig.apiBaseUrl);
    }

    _seenOnboarding = prefs.getBool(_onboardingKey) ?? false;
    _accessToken = prefs.getString(_accessKey);
    _refreshToken = prefs.getString(_refreshKey);

    final cachedUserRaw = prefs.getString(_userKey);
    if (cachedUserRaw != null && cachedUserRaw.isNotEmpty) {
      try {
        _user = UserProfile.fromJson(
          jsonDecode(cachedUserRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    if (_accessToken != null && _accessToken!.isNotEmpty) {
      if (JwtDecoder.isExpired(_accessToken!)) {
        final refreshed = await refreshSession();
        if (refreshed == null) {
          await _clearLocalSession();
        }
      } else {
        apiClient.setAccessToken(_accessToken);
      }
    }

    if (isAuthenticated) {
      try {
        await refreshProfile();
      } catch (_) {}
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> setBackendUrl(String url) async {
    AppConfig.setRuntimeApiUrl(url);
    apiClient.setBaseUrl(AppConfig.apiBaseUrl);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverUrlKey, AppConfig.apiBaseUrl);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    _seenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
    notifyListeners();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _busy = true;
    notifyListeners();
    try {
      final res = await api.login(email: email, password: password);
      await _applyAuthResponse(res);
      await refreshProfile();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogleToken({
    required String idToken,
    String role = 'CUSTOMER',
  }) async {
    _busy = true;
    notifyListeners();
    try {
      final res = await api.googleLogin(idToken: idToken, role: role);
      await _applyAuthResponse(res);
      await refreshProfile();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> applyRawAuthData(Map<String, dynamic> data) async {
    await _applyAuthResponse({'data': data});
    await refreshProfile();
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (!isAuthenticated) return;
    try {
      final me = await api.getAuthMe();
      var merged = me;
      if (me.role == 'CUSTOMER') {
        try {
          final customer = await api.getCustomerMe();
          merged = UserProfile(
            userId: customer.userId != 0 ? customer.userId : me.userId,
            fullName:
                customer.fullName.isNotEmpty ? customer.fullName : me.fullName,
            email: customer.email.isNotEmpty ? customer.email : me.email,
            role: me.role,
            roleId: me.roleId,
            mobile: customer.mobile ?? me.mobile,
            bloodGroup: customer.bloodGroup ?? me.bloodGroup,
            availableToDonate: customer.availableToDonate,
            isEmailVerified: me.isEmailVerified,
            verificationStatus: me.verificationStatus,
            organizationName: me.organizationName,
            district: customer.district ?? me.district,
            province: me.province,
            municipality: me.municipality,
            ward: me.ward,
            address: customer.address ?? me.address,
            gender: customer.gender ?? me.gender,
            dateOfBirth: customer.dateOfBirth ?? me.dateOfBirth,
            lastDonationDate:
                customer.lastDonationDate ?? me.lastDonationDate,
            nextEligibleDate:
                customer.nextEligibleDate ?? me.nextEligibleDate,
            totalDonations: customer.totalDonations,
            photoUrl: customer.photoUrl ?? me.photoUrl,
            gpsLat: customer.gpsLat ?? me.gpsLat,
            gpsLng: customer.gpsLng ?? me.gpsLng,
          );
        } catch (_) {}
      }
      _user = merged;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, jsonEncode(merged.toJson()));
      notifyListeners();
    } catch (_) {}
  }

  Future<String?> refreshSession() async {
    if (_refreshToken == null || _refreshToken!.isEmpty) return null;
    try {
      final res = await api.refreshToken(_refreshToken!);
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final newAccess = (data['accessToken'] ?? data['token'])?.toString();
      final newRefresh = data['refreshToken']?.toString();
      if (newAccess == null || newAccess.isEmpty) return null;
      _accessToken = newAccess;
      if (newRefresh != null && newRefresh.isNotEmpty) {
        _refreshToken = newRefresh;
      }
      apiClient.setAccessToken(_accessToken);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_accessKey, _accessToken!);
      if (_refreshToken != null) {
        await prefs.setString(_refreshKey, _refreshToken!);
      }
      notifyListeners();
      return _accessToken;
    } catch (_) {
      return null;
    }
  }

  Future<void> logout({bool allDevices = false}) async {
    try {
      if (isAuthenticated) {
        await api.logout(allDevices: allDevices);
      }
    } catch (_) {
      // Clear local session even if server call fails
    }
    await _clearLocalSession();
    notifyListeners();
  }

  Future<void> _applyAuthResponse(Map<String, dynamic> res) async {
    final data = res['data'] as Map<String, dynamic>? ?? res;
    final token = (data['accessToken'] ?? data['token'] ?? '').toString();
    final refresh = data['refreshToken']?.toString();
    if (token.isEmpty) {
      throw ApiException(
        statusCode: 500,
        message: 'Server did not return an access token.',
      );
    }
    _accessToken = token;
    _refreshToken = refresh;
    apiClient.setAccessToken(token);

    if (data['user'] is Map<String, dynamic>) {
      _user = UserProfile.fromJson(data['user'] as Map<String, dynamic>);
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, token);
    if (refresh != null && refresh.isNotEmpty) {
      await prefs.setString(_refreshKey, refresh);
    }
    if (_user != null) {
      await prefs.setString(_userKey, jsonEncode(_user!.toJson()));
    }
  }

  /// Clears the local session in response to a 401 from an authenticated
  /// request. The root gate watches [isAuthenticated] and returns to Login.
  Future<void> handleSessionExpired() async {
    if (!isAuthenticated && _user == null) return;
    await _clearLocalSession();
    notifyListeners();
  }

  Future<void> _clearLocalSession() async {
    _accessToken = null;
    _refreshToken = null;
    _user = null;
    apiClient.setAccessToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_userKey);
    await cache.clearAll();
  }
}

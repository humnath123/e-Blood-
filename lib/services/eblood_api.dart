import '../models/app_models.dart';
import 'api_client.dart';
import 'offline_cache_service.dart';

class EBloodApi {
  final ApiClient client;
  final OfflineCacheService cache;

  EBloodApi({required this.client, required this.cache});

  List<Map<String, dynamic>> _asList(
    dynamic raw, [
    List<String> keys = const ['items'],
  ]) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is Map) {
      for (final k in [...keys, 'items', 'rows', 'results', 'data']) {
        final v = raw[k];
        if (v is List) {
          return v
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return const [];
  }

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }

  // ---------------- HEALTH & AUTH ----------------
  Future<Map<String, dynamic>> health() => client.get('/health', auth: false);

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) => client.post(
    '/auth/login',
    body: {'email': email.trim(), 'password': password},
    auth: false,
  );

  Future<Map<String, dynamic>> sendAdminOtp(String email, {String? password}) =>
      client.post(
        '/auth/admin/otp/send',
        body: {
          'email': email.trim(),
          if (password != null && password.trim().isNotEmpty)
            'password': password.trim(),
        },
        auth: false,
      );

  Future<Map<String, dynamic>> resendAdminOtp({
    String? email,
    String? verificationToken,
  }) => client.post(
    '/auth/admin/otp/resend',
    body: {
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (verificationToken != null && verificationToken.isNotEmpty)
        'verificationToken': verificationToken,
    },
    auth: false,
  );

  Future<Map<String, dynamic>> verifyAdminOtp({
    required String email,
    required String otp,
    String? verificationToken,
  }) => client.post(
    '/auth/admin/otp/verify',
    body: {
      'email': email.trim(),
      'otp': otp.trim(),
      if (verificationToken != null && verificationToken.isNotEmpty)
        'verificationToken': verificationToken,
    },
    auth: false,
  );

  /// Requests a credential-change OTP (email or password change).
  /// The admin is authenticated either by the Bearer access token (when signed
  /// into the dashboard) or by the current email + password pair.
  Future<Map<String, dynamic>> requestAdminCredentialChangeOtp({
    required String currentEmail,
    required String currentPassword,
    required String changeType,
    String? newEmail,
  }) {
    final endpoint = changeType == 'EMAIL'
        ? '/auth/admin/credential/email-change/otp/send'
        : '/auth/admin/credential/password-change/otp/send';
    return client.post(
      endpoint,
      body: {
        'email': currentEmail.trim(),
        'password': currentPassword,
        if (newEmail != null && newEmail.trim().isNotEmpty)
          'newEmail': newEmail.trim(),
      },
    );
  }

  /// Verifies the credential-change OTP and then completes the change.
  /// Returns the backend response of the final "complete" call.
  Future<Map<String, dynamic>> confirmAdminCredentialChange({
    required String currentEmail,
    required String otp,
    required String changeType,
    String? newEmail,
    String? newPassword,
    String? credentialToken,
  }) async {
    final purpose = changeType == 'EMAIL' ? 'EMAIL_CHANGE' : 'PASSWORD_CHANGE';

    final verifyRes = await client.post(
      '/auth/admin/credential/otp/verify',
      body: {
        'email': currentEmail.trim(),
        'otp': otp.trim(),
        'purpose': purpose,
        if (credentialToken != null && credentialToken.isNotEmpty)
          'credentialToken': credentialToken,
      },
    );
    final verifyData = _asMap(verifyRes['data']);
    final verifiedToken =
        (verifyData['credentialToken'] ?? credentialToken ?? '').toString();

    final endpoint = changeType == 'EMAIL'
        ? '/auth/admin/credential/email-change/complete'
        : '/auth/admin/credential/password-change/complete';
    return client.post(
      endpoint,
      body: {
        if (newEmail != null && newEmail.trim().isNotEmpty)
          'newEmail': newEmail.trim(),
        if (newPassword != null && newPassword.trim().isNotEmpty)
          'newPassword': newPassword,
        if (verifiedToken.isNotEmpty) 'credentialToken': verifiedToken,
      },
    );
  }

  Future<Map<String, dynamic>> googleLogin({
    required String idToken,
    String role = 'CUSTOMER',
  }) => client.post(
    '/auth/google-login',
    body: {'idToken': idToken, 'role': role},
    auth: false,
  );

  Future<Map<String, dynamic>> refreshToken(String refreshToken) => client.post(
    '/auth/refresh',
    body: {'refreshToken': refreshToken},
    auth: false,
  );

  Future<void> logout({bool allDevices = false}) =>
      client.post(allDevices ? '/auth/logout-all' : '/auth/logout');

  Future<UserProfile> getAuthMe() async {
    final res = await client.get('/auth/me');
    return UserProfile.fromJson(_asMap(res['data']));
  }

  Future<Map<String, dynamic>> updateGlobalProfile(Map<String, dynamic> body) =>
      client.patch('/profile', body: body);

  Future<Map<String, dynamic>> registerCustomer(Map<String, dynamic> body) =>
      client.post('/auth/register-customer', body: body, auth: false);

  Future<Map<String, dynamic>> registerHospital(Map<String, dynamic> body) =>
      client.post('/auth/register-hospital', body: body, auth: false);

  Future<Map<String, dynamic>> registerNgo(Map<String, dynamic> body) =>
      client.post('/ngos/register', body: body, auth: false);

  Future<Map<String, dynamic>> registerBloodBank(Map<String, dynamic> body) =>
      client.post('/blood-banks/register', body: body, auth: false);

  Future<Map<String, dynamic>> registerOrganization(
    Map<String, dynamic> body,
  ) => client.post('/organizations/register', body: body, auth: false);

  Future<Map<String, dynamic>> registerBusiness(Map<String, dynamic> body) =>
      client.post('/businesses/register', body: body, auth: false);

  Future<Map<String, dynamic>> resubmitEntity(
    String type,
    int id,
    Map<String, dynamic> body,
  ) => client.post('/$type/$id/resubmit', body: body);

  Future<Map<String, dynamic>> verifyEmail({
    required int userId,
    required String token,
  }) => client.post(
    '/auth/verify-email',
    body: {'userId': userId, 'token': token},
    auth: false,
  );

  Future<Map<String, dynamic>> resendVerification() =>
      client.post('/auth/resend-verification');

  Future<Map<String, dynamic>> deactivateAccount(String password) =>
      client.post('/auth/deactivate', body: {'password': password});

  // ---------------- FORGOT PASSWORD ----------------
  Future<Map<String, dynamic>> forgotPassword(String email) => client.post(
    '/auth/forgot-password',
    body: {'email': email.trim()},
    auth: false,
  );

  Future<String> verifyResetCode({
    required String email,
    required String code,
  }) async {
    final res = await client.post(
      '/auth/verify-reset-code',
      body: {'email': email.trim(), 'code': code.trim()},
      auth: false,
    );
    return _asMap(res['data'])['resetToken'].toString();
  }

  Future<Map<String, dynamic>> resetPassword({
    required String resetToken,
    required String newPassword,
  }) => client.post(
    '/auth/reset-password',
    body: {'resetToken': resetToken, 'newPassword': newPassword},
    auth: false,
  );

  Future<Map<String, dynamic>> requestPasswordReset(String email) =>
      client.post(
        '/auth/password-reset-request',
        body: {'email': email.trim()},
        auth: false,
      );

  Future<Map<String, dynamic>> confirmPasswordReset(
    Map<String, dynamic> body,
  ) => client.post('/auth/password-reset', body: body, auth: false);

  // ---------------- GLOBAL PREFERENCES, LOCALIZATION, SUPPORT, FAQ, ACTIVITY ----------------
  Future<Map<String, dynamic>> getPreferences() async {
    final res = await client.get('/preferences');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updatePreferences(Map<String, dynamic> body) =>
      client.put('/preferences', body: body);

  Future<Map<String, String>> getTranslations(String lang) async {
    final res = await client.get(
      '/translations',
      query: {'lang': lang},
      auth: false,
    );
    final raw = _asMap(res['data']);
    final mapRaw = raw['translations'] is Map
        ? _asMap(raw['translations'])
        : raw;
    final out = <String, String>{};
    mapRaw.forEach((k, v) {
      if (v != null && v is! Map && v is! List) {
        out[k] = v.toString();
      }
    });
    return out;
  }

  Future<Map<String, dynamic>> getDateFormat() async {
    final res = await client.get('/date-format', auth: false);
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> convertDate({
    required String date,
    String from = 'AD',
  }) async {
    final res = await client.get(
      '/convert',
      query: {'date': date, 'from': from},
      auth: false,
    );
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> postLocalizationPreferences({
    required String language,
    required String dateFormat,
  }) => client.post(
    '/preferences',
    body: {'language': language, 'dateFormat': dateFormat},
  );

  Future<List<Map<String, dynamic>>> getFaq({String locale = 'en'}) async {
    final res = await client.get(
      '/faq',
      query: {'locale': locale},
      auth: false,
    );
    return _asList(res['data'], ['faqs', 'questions']);
  }

  Future<List<Map<String, dynamic>>> getActivityHistory() async {
    final res = await client.get('/activity');
    return _asList(res['data'], ['activities', 'logs']);
  }

  Future<List<Map<String, dynamic>>> getSupportTickets() async {
    final res = await client.get('/support/tickets');
    return _asList(res['data'], ['tickets']);
  }

  Future<Map<String, dynamic>> createSupportTicket(Map<String, dynamic> body) =>
      client.post('/support/tickets', body: body);

  Future<Map<String, dynamic>> getSupportTicketDetail(int id) async {
    final res = await client.get('/support/tickets/$id');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> replySupportTicket(int id, String message) =>
      client.post('/support/tickets/$id/messages', body: {'message': message});

  Future<Map<String, dynamic>> updateSupportTicket(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/support/tickets/$id', body: body);

  Future<Map<String, dynamic>> submitStarFeedback({
    required int rating,
    String? comment,
    String? category,
  }) => client.post(
    '/feedback',
    body: {
      'rating': rating,
      if (comment != null && comment.isNotEmpty) 'comment': comment,
      if (category != null && category.isNotEmpty) 'category': category,
    },
  );

  // ---------------- NEPAL LOCATIONS ----------------
  Future<List<LocationItem>> getProvinces() async {
    final res = await client.get('/locations/provinces', auth: false);
    return _asList(res['data'], [
      'provinces',
    ]).map(LocationItem.fromJson).toList();
  }

  Future<List<LocationItem>> getDistricts(int provinceId) async {
    final res = await client.get(
      '/locations/provinces/$provinceId/districts',
      auth: false,
    );
    return _asList(res['data'], [
      'districts',
    ]).map(LocationItem.fromJson).toList();
  }

  Future<List<LocationItem>> getMunicipalities(int districtId) async {
    final res = await client.get(
      '/locations/districts/$districtId/municipalities',
      auth: false,
    );
    return _asList(res['data'], [
      'municipalities',
    ]).map(LocationItem.fromJson).toList();
  }

  // ---------------- CUSTOMER / DONOR ----------------
  Future<UserProfile> getCustomerMe() async {
    final res = await client.get('/customer/me');
    final data = _asMap(res['data']);
    await cache.saveJson('customer_me', data);
    return UserProfile.fromJson(data);
  }

  Future<Map<String, dynamic>> updateMyLocation({
    required double latitude,
    required double longitude,
    String? district,
    String? address,
  }) => client.patch(
    '/customer/location',
    body: {
      'latitude': latitude,
      'longitude': longitude,
      if (district != null && district.isNotEmpty) 'district': district,
      if (address != null && address.isNotEmpty) 'address': address,
    },
  );

  Future<Map<String, dynamic>> updateMyProfile(Map<String, dynamic> body) =>
      client.patch('/profile', body: body);

  Future<Map<String, dynamic>> updateCustomerProfileDetails(
    Map<String, dynamic> body,
  ) => client.patch('/customer/profile-details', body: body);

  Future<bool> setAvailability(bool available) async {
    final res = await client.patch(
      '/customer/availability',
      body: {'available': available},
    );
    return _asMap(res['data'])['availableToDonate'] == true;
  }

  Future<List<Map<String, dynamic>>> getCustomerNearby({
    double? latitude,
    double? longitude,
    double radiusKm = 25,
    int limit = 20,
  }) async {
    final res = await client.get(
      '/customer/nearby',
      query: {
        'latitude': latitude,
        'longitude': longitude,
        'radiusKm': radiusKm,
        'limit': limit,
      },
    );
    return _asList(res['data'], ['facilities', 'hospitals', 'nearby']);
  }

  Future<List<DonorMatchModel>> getCustomerSentInvitations() async {
    final res = await client.get('/customer/invitations');
    return _asList(res['data'], [
      'invitations',
      'matches',
    ]).map(DonorMatchModel.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> getFavorites() async {
    final res = await client.get('/customer/favorites');
    return _asList(res['data'], ['favorites', 'hospitals']);
  }

  Future<Map<String, dynamic>> addFavorite({
    required int hospitalId,
    bool notifyOnShortage = true,
  }) => client.post(
    '/customer/favorites',
    body: {'hospitalId': hospitalId, 'notifyOnShortage': notifyOnShortage},
  );

  Future<void> removeFavorite(int favoriteId) =>
      client.delete('/customer/favorites/$favoriteId');

  Future<List<Map<String, dynamic>>> getEmergencyContacts() async {
    final res = await client.get('/customer/emergency-contacts');
    return _asList(res['data'], ['contacts']);
  }

  Future<Map<String, dynamic>> createEmergencyContact(
    Map<String, dynamic> body,
  ) => client.post('/customer/emergency-contacts', body: body);

  Future<Map<String, dynamic>> updateEmergencyContact(
    int id,
    Map<String, dynamic> body,
  ) => client.put('/customer/emergency-contacts/$id', body: body);

  Future<void> deleteEmergencyContact(int id) =>
      client.delete('/customer/emergency-contacts/$id');

  Future<List<BloodRequestModel>> getNearbyOpenRequests({
    bool compatible = true,
    String? priority,
    double radiusKm = 25,
  }) async {
    final res = await client.get(
      '/customer/nearby-requests',
      query: {
        'compatible': compatible,
        if (priority != null && priority.isNotEmpty) 'priority': priority,
        'radiusKm': radiusKm,
      },
    );
    return _asList(res['data'], [
      'requests',
    ]).map(BloodRequestModel.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> getAppointments() async {
    final res = await client.get('/customer/appointments');
    return _asList(res['data'], ['appointments']);
  }

  Future<Map<String, dynamic>> createAppointment(Map<String, dynamic> body) =>
      client.post('/customer/appointments', body: body);

  Future<Map<String, dynamic>> getAppointmentDetail(int id) async {
    final res = await client.get('/customer/appointments/$id');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateAppointment(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/customer/appointments/$id', body: body);

  Future<Map<String, dynamic>> getEligibility() async {
    final res = await client.get('/customer/eligibility');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getDonorEligibility(int userId) async {
    final res = await client.get('/donor/eligibility/$userId');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getDonorIdCard(int userId) async {
    final res = await client.get('/donor/id-card/$userId');
    return _asMap(res['data']);
  }

  String donorIdCardDownloadUrl(int userId) =>
      '${client.baseUrl}/donor/id-card/$userId/download';

  Future<Map<String, dynamic>> getDonorSignature(int userId) async {
    final res = await client.get('/donor/signature/$userId');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> verifyDonorSignature({
    required String payload,
    required String signature,
  }) async {
    final res = await client.get(
      '/donor/verify-signature',
      query: {'payload': payload, 'signature': signature},
      auth: false,
    );
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> verifyDonorId(String donorId) async {
    final res = await client.get('/donor/verify/$donorId', auth: false);
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getBadges() async {
    final res = await client.get('/badges');
    return _asList(res['data'], ['badges']);
  }

  Future<List<Map<String, dynamic>>> getEarnedBadges() async {
    final res = await client.get('/badges/earned');
    return _asList(res['data'], ['badges']);
  }

  Future<List<Map<String, dynamic>>> getAchievements() async {
    final res = await client.get('/achievements');
    return _asList(res['data'], ['achievements']);
  }

  Future<List<Map<String, dynamic>>> getMonthlyLeaderboard() async {
    final res = await client.get('/leaderboard/monthly');
    return _asList(res['data'], ['leaderboard', 'leaders', 'donors']);
  }

  Future<List<Map<String, dynamic>>> getAllTimeLeaderboard() async {
    final res = await client.get('/leaderboard/all-time');
    return _asList(res['data'], ['leaderboard', 'leaders', 'donors']);
  }

  Future<Map<String, dynamic>> getPrivacySettings() async {
    final res = await client.get('/customer/privacy');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updatePrivacySettings(
    Map<String, dynamic> body,
  ) => client.put('/customer/privacy', body: body);

  Future<List<DonationRecord>> getDonations() async {
    try {
      final res = await client.get('/donations');
      final rows = _asList(res['data'], ['donations']);
      await cache.saveJson('donations', rows);
      return rows.map(DonationRecord.fromJson).toList();
    } catch (e) {
      final cached = await cache.loadJson('donations');
      if (cached is List) {
        return cached
            .whereType<Map>()
            .map((x) => DonationRecord.fromJson(Map<String, dynamic>.from(x)))
            .toList();
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getStaffDonations() async {
    final res = await client.get('/donations/manage');
    return _asList(res['data'], ['donations']);
  }

  Future<Map<String, dynamic>> scheduleDonation(Map<String, dynamic> body) =>
      client.post('/donations', body: body);

  Future<Map<String, dynamic>> confirmDonation(int donationId) =>
      client.post('/donations/$donationId/confirm');

  Future<Map<String, dynamic>> submitDonationResult({
    required int donationId,
    required String summary,
    required bool abnormal,
  }) => client.post(
    '/donations/$donationId/result',
    body: {'summary': summary, 'abnormal': abnormal},
  );

  Future<List<RewardModel>> getRewards() async {
    final res = await client.get('/rewards');
    return _asList(res['data'], ['rewards']).map(RewardModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> claimReward(int rewardId) =>
      client.post('/rewards/$rewardId/claim');

  Future<List<Map<String, dynamic>>> getDonorNetworkMap() async {
    try {
      final res = await client.get('/donor-matching/network-map');
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final rows =
          (data['donors'] as List?) ?? (res['data'] as List?) ?? const [];
      return rows.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<NotificationItem>> getNotifications() async {
    final res = await client.get('/notifications');
    return _asList(res['data'], [
      'notifications',
    ]).map(NotificationItem.fromJson).toList();
  }

  Future<void> markNotificationRead(int notificationId) =>
      client.put('/notifications/$notificationId/read');

  Future<void> markAllNotificationsRead() =>
      client.put('/notifications/read-all');

  Future<void> deleteNotification(int notificationId) =>
      client.delete('/notifications/$notificationId');

  Future<Map<String, dynamic>> getNotificationPreferences() async {
    final res = await client.get('/preferences');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateNotificationPreferences(
    Map<String, dynamic> body,
  ) => client.put('/preferences', body: body);

  // ---------------- CAMPS & EVENTS ----------------
  Future<List<CampEventModel>> getCamps() async {
    try {
      final res = await client.get('/camps');
      final rows = _asList(res['data'], ['camps']);
      await cache.saveJson('camps', rows);
      return rows.map(CampEventModel.fromJson).toList();
    } catch (e) {
      final cached = await cache.loadJson('camps');
      if (cached is List) {
        return cached
            .whereType<Map>()
            .map((x) => CampEventModel.fromJson(Map<String, dynamic>.from(x)))
            .toList();
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getCampsCalendar() async {
    final res = await client.get('/events/calendar', auth: false);
    return _asList(res['data'], ['calendar', 'camps', 'events']);
  }

  Future<Map<String, dynamic>> getCampsGeoJson() async {
    final res = await client.get('/events/geojson', auth: false);
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> createCamp(Map<String, dynamic> body) =>
      client.post('/camps', body: body);

  Future<Map<String, dynamic>> joinCamp(int campId) =>
      client.post('/camps/$campId/join');

  Future<Map<String, dynamic>> leaveCamp(int campId) =>
      client.delete('/camps/$campId/join');

  Future<Map<String, dynamic>> registerForCamp(int campId) =>
      client.post('/events/$campId/register');

  Future<Map<String, dynamic>> unregisterFromCamp(int campId) =>
      client.delete('/events/$campId/register');

  Future<Map<String, dynamic>> updateCampStatus(int campId, String status) =>
      client.put('/events/$campId/status', body: {'status': status});

  Future<List<Map<String, dynamic>>> getCampRegistrations(int campId) async {
    final res = await client.get('/events/$campId/registrations');
    return _asList(res['data'], ['registrations', 'donors']);
  }

  Future<Map<String, dynamic>> getCampReport(int campId) async {
    final res = await client.get('/events/$campId/report');
    return _asMap(res['data']);
  }

  String campReportPdfUrl(int campId) =>
      '${client.baseUrl}/events/$campId/report/pdf';

  Future<List<CampEventModel>> getEvents({
    String? status,
    String? category,
    String? district,
    String? search,
  }) async {
    final res = await client.get(
      '/events',
      query: {
        'status': status,
        'category': category,
        'district': district,
        'search': search,
      },
      auth: false,
    );
    return _asList(res['data'], [
      'events',
    ]).map(CampEventModel.fromJson).toList();
  }

  Future<List<CampEventModel>> getNgoEvents(int ngoId) async {
    final res = await client.get('/events', query: {'organizerId': ngoId});
    return _asList(res['data'], [
      'events',
    ]).map(CampEventModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> createEvent(Map<String, dynamic> body) =>
      client.post('/events', body: body);

  Future<Map<String, dynamic>> registerForEvent(int eventId) =>
      client.post('/events/$eventId/register');

  Future<Map<String, dynamic>> cancelEventRegistration(int eventId) =>
      client.delete('/events/$eventId/register');

  Future<Map<String, dynamic>> updateEventStatus(int eventId, String status) =>
      client.put('/events/$eventId/status', body: {'status': status});

  // ---------------- AVAILABILITY, NETWORK STOCK & HOSPITALS / BLOOD BANKS ----------------
  Future<List<AvailabilityItem>> searchBloodAvailability({
    String? bloodGroup,
    String? component,
    int? districtId,
    double? lat,
    double? lon,
  }) async {
    final res = await client.get(
      '/blood-availability',
      query: {
        'blood_group': bloodGroup,
        'component': component,
        'district_id': districtId,
        'lat': lat,
        'lon': lon,
      },
      auth: false,
    );
    return _asList(res['data'], [
      'availability',
      'stock',
    ]).map(AvailabilityItem.fromJson).toList();
  }

  Future<List<AvailabilityItem>> searchNetworkStock({
    String? bloodGroup,
    String? component,
    double? latitude,
    double? longitude,
    double radiusKm = 50,
    bool surplusOnly = false,
  }) async {
    final res = await client.get(
      '/network/stock',
      query: {
        'bloodGroup': bloodGroup,
        'component': component,
        'latitude': latitude,
        'longitude': longitude,
        'radiusKm': radiusKm,
        if (surplusOnly) 'surplusOnly': true,
      },
    );
    return _asList(res['data'], [
      'stock',
      'facilities',
      'networkStock',
    ]).map(AvailabilityItem.fromJson).toList();
  }

  Future<Map<String, dynamic>> subscribeAvailabilityAlert({
    required String bloodGroup,
    required String component,
    int? districtId,
  }) => client.post(
    '/blood-availability/notify',
    body: {
      'blood_group': bloodGroup,
      'component': component,
      if (districtId != null) 'district_id': districtId,
    },
  );

  Future<List<Map<String, dynamic>>> getApprovedHospitals() async {
    final res = await client.get('/hospitals', auth: false);
    return _asList(res['data'], ['hospitals']);
  }

  Future<List<Map<String, dynamic>>> getApprovedBloodBanks() async {
    final res = await client.get('/blood-banks', auth: false);
    return _asList(res['data'], ['bloodBanks', 'blood_banks']);
  }

  Future<List<Map<String, dynamic>>> getInventoryFacilities() async {
    final res = await client.get('/inventory/facilities');
    return _asList(res['data'], ['facilities']);
  }

  Future<List<Map<String, dynamic>>> getInventoryBatches() async {
    final res = await client.get('/inventory/batches');
    return _asList(res['data'], ['batches', 'inventory']);
  }

  Future<List<Map<String, dynamic>>> getBloodBankStock(int bloodBankId) async {
    final res = await client.get('/blood-banks/$bloodBankId/stock');
    return _asList(res['data'], ['stock']);
  }

  Future<Map<String, dynamic>> addBloodBankStock({
    required int bloodBankId,
    required String bloodGroup,
    required String component,
    required int units,
    String? collectionDate,
    String? expiryDate,
  }) => client.post(
    '/blood-banks/$bloodBankId/stock',
    body: {
      'blood_group': bloodGroup,
      'component': component,
      'units': units,
      if (collectionDate != null) 'collection_date': collectionDate,
      if (expiryDate != null) 'expiry_date': expiryDate,
    },
  );

  Future<Map<String, dynamic>> reserveBloodBankStock({
    required int bloodBankId,
    required String bloodGroup,
    required String component,
    required int units,
  }) => client.post(
    '/blood-banks/$bloodBankId/reserve',
    body: {'blood_group': bloodGroup, 'component': component, 'units': units},
  );

  // ---------------- INVENTORY ALERTS ----------------
  Future<List<Map<String, dynamic>>> getInventoryGroups() async {
    final res = await client.get('/inventory/groups');
    return _asList(res['data'], ['components', 'groups']);
  }

  Future<List<Map<String, dynamic>>> getLowStockAlerts({
    int threshold = 5,
  }) async {
    final res = await client.get(
      '/inventory/low-stock',
      query: {'threshold': threshold},
    );
    return _asList(res['data'], ['low_stock', 'lowStock']);
  }

  Future<List<Map<String, dynamic>>> getExpiryAlerts({int days = 7}) async {
    final res = await client.get(
      '/inventory/expiry-alerts',
      query: {'days': days},
    );
    return _asList(res['data'], ['expiring', 'expiring_soon', 'expiry_alerts']);
  }

  Future<List<Map<String, dynamic>>> getInventoryByGroup(String group) async {
    final encoded = Uri.encodeComponent(group);
    final res = await client.get('/inventory/$encoded');
    final data = _asMap(res['data']);
    final inv = data['inventory'];
    if (inv is List) {
      return inv
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (inv is Map) {
      return [Map<String, dynamic>.from(inv)];
    }
    return _asList(res['data'], ['inventory']);
  }

  Future<Map<String, dynamic>> addInventoryBatch(Map<String, dynamic> body) =>
      client.post('/inventory', body: body);

  Future<Map<String, dynamic>> collectInventory(int id) =>
      client.put('/inventory/$id/collect');

  Future<Map<String, dynamic>> releaseInventory(int id) =>
      client.put('/inventory/$id/release');

  Future<Map<String, dynamic>> reserveInventory(int id, int units) =>
      client.put('/inventory/$id/reserve', body: {'units': units});

  Future<Map<String, dynamic>> discardInventory(int id, String reason) =>
      client.put('/inventory/$id/discard', body: {'reason': reason});

  // ---------------- BLOOD REQUESTS, SOS, TIMELINE & BROADCASTS ----------------
  Future<List<BloodRequestModel>> getBloodRequests({
    String? status,
    String? bloodGroup,
    String? priority,
  }) async {
    final res = await client.get(
      '/blood-requests',
      query: {
        'status': status,
        'blood_group': bloodGroup,
        'priority': priority,
      },
    );
    return _asList(res['data'], [
      'requests',
    ]).map(BloodRequestModel.fromJson).toList();
  }

  Future<List<BloodRequestModel>> getMyBloodRequests() async {
    final res = await client.get('/blood-requests/user/my-requests');
    return _asList(res['data'], [
      'requests',
    ]).map(BloodRequestModel.fromJson).toList();
  }

  Future<List<BloodRequestModel>> getActiveSosRequests() async {
    final res = await client.get('/blood-requests/sos/active');
    return _asList(res['data'], [
      'requests',
      'sosRequests',
    ]).map(BloodRequestModel.fromJson).toList();
  }

  Future<BloodRequestModel> createBloodRequest(
    Map<String, dynamic> body,
  ) async {
    final res = await client.post('/blood-requests', body: body);
    final data = _asMap(res['data']);
    return BloodRequestModel.fromJson(
      data['request'] is Map ? _asMap(data['request']) : data,
    );
  }

  Future<BloodRequestModel> triggerOneTapSos(Map<String, dynamic> body) async {
    final res = await client.post('/blood-requests/sos', body: body);
    final data = _asMap(res['data']);
    return BloodRequestModel.fromJson(
      data['request'] is Map ? _asMap(data['request']) : data,
    );
  }

  Future<Map<String, dynamic>> getRequestDetail(int id) async {
    final res = await client.get('/blood-requests/$id');
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getRequestTimeline(int id) async {
    final res = await client.get('/blood-requests/$id/timeline');
    return _asList(res['data'], ['timeline', 'events', 'steps']);
  }

  Future<BloodRequestModel> acceptBloodRequest(int id) async {
    final res = await client.put('/blood-requests/$id/accept');
    final data = _asMap(res['data']);
    return BloodRequestModel.fromJson(
      data['request'] is Map ? _asMap(data['request']) : data,
    );
  }

  Future<BloodRequestModel> rejectBloodRequest(int id, String reason) async {
    final res = await client.put(
      '/blood-requests/$id/reject',
      body: {'reason': reason},
    );
    final data = _asMap(res['data']);
    return BloodRequestModel.fromJson(
      data['request'] is Map ? _asMap(data['request']) : data,
    );
  }

  Future<BloodRequestModel> cancelBloodRequest(int id) async {
    final res = await client.put('/blood-requests/$id/cancel');
    final data = _asMap(res['data']);
    return BloodRequestModel.fromJson(
      data['request'] is Map ? _asMap(data['request']) : data,
    );
  }

  Future<Map<String, dynamic>> launchEmergencyBroadcast(
    int requestId, {
    int radiusKm = 25,
    String? message,
  }) => client.post(
    '/requests/$requestId/broadcast',
    body: {
      'radiusKm': radiusKm,
      if (message != null && message.isNotEmpty) 'message': message,
    },
  );

  Future<Map<String, dynamic>> getRequestBroadcast(int requestId) async {
    final res = await client.get('/requests/$requestId/broadcast');
    return _asMap(res['data']);
  }

  Future<List<BroadcastAlertModel>> getMyBroadcasts() async {
    final res = await client.get('/broadcasts/mine');
    return _asList(res['data'], [
      'broadcasts',
      'alerts',
    ]).map(BroadcastAlertModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> respondBroadcast(
    int broadcastId,
    String response,
  ) => client.patch(
    '/broadcasts/$broadcastId/respond',
    body: {'response': response},
  );

  // ---------------- DONOR MATCHING & SMART MATCHING ----------------
  Future<List<Map<String, dynamic>>> findNearbyDonors({
    String? bloodGroup,
    String? component,
    double maxDistanceKm = 15,
    double latitude = 27.7172,
    double longitude = 85.3240,
  }) async {
    final res = await client.get(
      '/donor-matching/nearby',
      query: {
        'group': bloodGroup,
        'component': component,
        'max_distance_km': maxDistanceKm,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return _asList(res['data'], ['donors']);
  }

  Future<List<SmartDonorMatchModel>> getRequestSmartMatches(
    int requestId,
  ) async {
    final res = await client.get('/requests/$requestId/matches');
    return _asList(res['data'], [
      'matches',
      'donors',
    ]).map(SmartDonorMatchModel.fromJson).toList();
  }

  Future<List<SmartDonorMatchModel>> getSmartDonorMatching({
    String? bloodGroup,
    double? latitude,
    double? longitude,
    double radiusKm = 25,
  }) async {
    final res = await client.get(
      '/donor-matching/smart',
      query: {
        'bloodGroup': bloodGroup,
        'latitude': latitude,
        'longitude': longitude,
        'radiusKm': radiusKm,
      },
    );
    return _asList(res['data'], [
      'matches',
      'donors',
    ]).map(SmartDonorMatchModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> notifyMatchedDonors(Map<String, dynamic> body) =>
      client.post('/donor-matching/notify-matched', body: body);

  Future<Map<String, dynamic>> inviteDonor(Map<String, dynamic> body) =>
      client.post('/donor-matching/invite', body: body);

  Future<Map<String, List<DonorMatchModel>>> getDonorInvitations() async {
    final res = await client.get('/donor-matching/mine');
    final data = _asMap(res['data']);
    final recRaw = (data['received'] as List?) ?? const [];
    final sentRaw = (data['sent'] as List?) ?? const [];
    return {
      'received': recRaw
          .whereType<Map>()
          .map((e) => DonorMatchModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      'sent': sentRaw
          .whereType<Map>()
          .map((e) => DonorMatchModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    };
  }

  Future<Map<String, dynamic>> acceptDonorInvitation(int matchId) =>
      client.put('/donor-matching/$matchId/accept');

  Future<Map<String, dynamic>> declineDonorInvitation(int matchId) =>
      client.put('/donor-matching/$matchId/decline');

  // ---------------- HOSPITAL WORKSPACE (/hospital/*) ----------------
  Future<Map<String, dynamic>> getHospitalProfile() async {
    final res = await client.get('/hospital/profile');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateHospitalProfile(
    Map<String, dynamic> body,
  ) => client.put('/hospital/profile', body: body);

  Future<Map<String, dynamic>> getHospitalAnalytics({int days = 30}) async {
    final res = await client.get('/hospital/analytics', query: {'days': days});
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getHospitalInventory() async {
    final res = await client.get('/hospital/inventory');
    return _asList(res['data'], ['inventory', 'stock']);
  }

  Future<Map<String, dynamic>> updateHospitalInventory(
    Map<String, dynamic> body,
  ) => client.post('/hospital/inventory', body: body);

  Future<List<Map<String, dynamic>>> getHospitalParLevels() async {
    final res = await client.get('/hospital/inventory/par');
    return _asList(res['data'], ['parLevels', 'par']);
  }

  Future<Map<String, dynamic>> updateHospitalParLevels(
    Map<String, dynamic> body,
  ) => client.put('/hospital/inventory/par', body: body);

  Future<List<Map<String, dynamic>>> getHospitalInventoryAlerts({
    bool unreadOnly = false,
  }) async {
    final res = await client.get(
      '/hospital/inventory/alerts',
      query: {if (unreadOnly) 'unread': true},
    );
    return _asList(res['data'], ['alerts']);
  }

  Future<Map<String, dynamic>> markHospitalAlertRead(int alertId) =>
      client.post('/hospital/inventory/alerts/$alertId/read');

  Future<List<BloodRequestModel>> getHospitalRequests() async {
    final res = await client.get('/hospital/requests');
    return _asList(res['data'], [
      'requests',
    ]).map(BloodRequestModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> patchHospitalRequest(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/hospital/requests/$id', body: body);

  Future<List<Map<String, dynamic>>> getHospitalAppointments({
    String? status,
    String? date,
  }) async {
    final res = await client.get(
      '/hospital/appointments',
      query: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (date != null && date.isNotEmpty) 'date': date,
      },
    );
    return _asList(res['data'], ['appointments']);
  }

  Future<Map<String, dynamic>> updateHospitalAppointmentStatus(
    int id,
    String status,
  ) => client.post(
    '/hospital/appointments/$id/status',
    body: {'status': status},
  );

  Future<List<Map<String, dynamic>>> getHospitalDonations() async {
    final res = await client.get('/hospital/donations');
    return _asList(res['data'], ['donations']);
  }

  Future<Map<String, dynamic>> recordHospitalCollection(
    Map<String, dynamic> body,
  ) => client.post('/hospital/collections', body: body);

  Future<List<Map<String, dynamic>>> getHospitalIssues() async {
    final res = await client.get('/hospital/issues');
    return _asList(res['data'], ['issues']);
  }

  Future<Map<String, dynamic>> createHospitalIssue(Map<String, dynamic> body) =>
      client.post('/hospital/issues', body: body);

  Future<List<Map<String, dynamic>>> getHospitalStaff() async {
    final res = await client.get('/hospital/staff');
    return _asList(res['data'], ['staff', 'members']);
  }

  Future<Map<String, dynamic>> addHospitalStaff(Map<String, dynamic> body) =>
      client.post('/hospital/staff', body: body);

  Future<Map<String, dynamic>> updateHospitalStaff(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/hospital/staff/$id', body: body);

  Future<void> deleteHospitalStaff(int id) =>
      client.delete('/hospital/staff/$id');

  Future<Map<String, dynamic>> inviteHospitalStaff(Map<String, dynamic> body) =>
      client.post('/hospital/staff/invite', body: body);

  Future<List<Map<String, dynamic>>> getHospitalBranches() async {
    final res = await client.get('/hospital/branches');
    return _asList(res['data'], ['branches']);
  }

  Future<Map<String, dynamic>> createHospitalBranch(
    Map<String, dynamic> body,
  ) => client.post('/hospital/branches', body: body);

  Future<Map<String, dynamic>> updateHospitalBranch(
    int id,
    Map<String, dynamic> body,
  ) => client.put('/hospital/branches/$id', body: body);

  Future<void> deleteHospitalBranch(int id) =>
      client.delete('/hospital/branches/$id');

  Future<List<Map<String, dynamic>>> getHospitalTransfers() async {
    final res = await client.get('/hospital/transfers');
    return _asList(res['data'], ['transfers']);
  }

  Future<Map<String, dynamic>> createHospitalTransfer(
    Map<String, dynamic> body,
  ) => client.post('/hospital/transfers', body: body);

  Future<Map<String, dynamic>> updateHospitalTransfer(int id, String action) =>
      client.patch('/hospital/transfers/$id', body: {'action': action});

  Future<List<CampEventModel>> getHospitalCamps() async {
    final res = await client.get('/hospital/camps');
    return _asList(res['data'], [
      'camps',
    ]).map(CampEventModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> getHospitalReport(
    String kind, {
    String format = 'json',
  }) async {
    final res = await client.get(
      '/hospital/reports/$kind',
      query: {'format': format},
    );
    return _asMap(res['data']);
  }

  String hospitalReportCsvUrl(String kind) =>
      '${client.baseUrl}/hospital/reports/$kind?format=csv';

  Future<List<Map<String, dynamic>>> getHospitalAuditLogs() async {
    final res = await client.get('/hospital/audit-logs');
    return _asList(res['data'], ['logs', 'auditLogs']);
  }

  Future<List<DemandForecastModel>> getHospitalForecast({
    int horizonDays = 7,
  }) async {
    final res = await client.get(
      '/hospital/forecast',
      query: {'horizonDays': horizonDays},
    );
    return _asList(res['data'], [
      'forecasts',
      'predictions',
    ]).map(DemandForecastModel.fromJson).toList();
  }

  // ---------------- BLOOD BANK WORKSPACE (/bloodbank/*) ----------------
  Future<Map<String, dynamic>> getBloodBankProfile() async {
    final res = await client.get('/bloodbank/profile');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateBloodBankProfile(
    Map<String, dynamic> body,
  ) => client.put('/bloodbank/profile', body: body);

  Future<List<Map<String, dynamic>>> getBloodBankUnits({
    String? status,
    String? bloodGroup,
    String? component,
    int? expiringInDays,
  }) async {
    final res = await client.get(
      '/bloodbank/units',
      query: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (bloodGroup != null && bloodGroup.isNotEmpty)
          'bloodGroup': bloodGroup,
        if (component != null && component.isNotEmpty) 'component': component,
        'expiringInDays': expiringInDays,
      },
    );
    return _asList(res['data'], ['units']);
  }

  Future<Map<String, dynamic>> createBloodBankUnit(Map<String, dynamic> body) =>
      client.post('/bloodbank/units', body: body);

  Future<Map<String, dynamic>> scanBloodBankUnit(String barcode) async {
    final res = await client.get(
      '/bloodbank/units/scan/${Uri.encodeComponent(barcode)}',
    );
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getExpiringBloodUnits({
    int days = 7,
  }) async {
    final res = await client.get(
      '/bloodbank/units/expiring',
      query: {'days': days},
    );
    return _asList(res['data'], ['units', 'expiring']);
  }

  Future<Map<String, dynamic>> updateBloodUnitStatus(
    int unitId,
    String status,
  ) =>
      client.patch('/bloodbank/units/$unitId/status', body: {'status': status});

  Future<Map<String, dynamic>> discardBloodUnit(int unitId, String reason) =>
      client.post('/bloodbank/units/$unitId/discard', body: {'reason': reason});

  Future<Map<String, dynamic>> expireOverdueUnits() =>
      client.post('/bloodbank/units/expire-overdue');

  Future<List<Map<String, dynamic>>> getBloodBankComponentInventory() async {
    final res = await client.get('/bloodbank/inventory/components');
    return _asList(res['data'], ['components', 'inventory']);
  }

  Future<List<Map<String, dynamic>>> getColdChainLogs({
    bool breachesOnly = false,
  }) async {
    final res = await client.get(
      '/bloodbank/temperature',
      query: {if (breachesOnly) 'breaches': true},
    );
    return _asList(res['data'], ['logs', 'readings', 'temperature']);
  }

  Future<Map<String, dynamic>> logColdChainTemp(Map<String, dynamic> body) =>
      client.post('/bloodbank/temperature', body: body);

  Future<List<Map<String, dynamic>>> getCrossmatches() async {
    final res = await client.get('/bloodbank/crossmatch');
    return _asList(res['data'], ['crossmatches']);
  }

  Future<Map<String, dynamic>> createCrossmatch(Map<String, dynamic> body) =>
      client.post('/bloodbank/crossmatch', body: body);

  Future<List<Map<String, dynamic>>> getReservations() async {
    final res = await client.get('/bloodbank/reservations');
    return _asList(res['data'], ['reservations']);
  }

  Future<Map<String, dynamic>> createReservation(Map<String, dynamic> body) =>
      client.post('/bloodbank/reservations', body: body);

  Future<Map<String, dynamic>> updateReservation(int id, String action) =>
      client.patch('/bloodbank/reservations/$id', body: {'action': action});

  Future<List<Map<String, dynamic>>> getBloodBankIssues() async {
    final res = await client.get('/bloodbank/issues');
    return _asList(res['data'], ['issues', 'dispatches']);
  }

  Future<Map<String, dynamic>> createBloodBankIssue(
    Map<String, dynamic> body,
  ) => client.post('/bloodbank/issues', body: body);

  Future<List<Map<String, dynamic>>> getBloodBankTransfers() async {
    final res = await client.get('/bloodbank/transfers');
    return _asList(res['data'], ['transfers']);
  }

  Future<Map<String, dynamic>> createBloodBankTransfer(
    Map<String, dynamic> body,
  ) => client.post('/bloodbank/transfers', body: body);

  Future<Map<String, dynamic>> updateBloodBankTransfer(int id, String action) =>
      client.patch('/bloodbank/transfers/$id', body: {'action': action});

  Future<List<Map<String, dynamic>>> getBloodBankSupplyRequests() async {
    final res = await client.get('/bloodbank/supply-requests');
    return _asList(res['data'], ['requests', 'supplyRequests']);
  }

  Future<Map<String, dynamic>> fulfillSupplyRequest(
    int id,
    Map<String, dynamic> body,
  ) => client.post('/bloodbank/supply-requests/$id/fulfill', body: body);

  Future<List<Map<String, dynamic>>> getBloodBankDonors({
    String? search,
    String? bloodGroup,
  }) async {
    final res = await client.get(
      '/bloodbank/donors',
      query: {
        if (search != null && search.isNotEmpty) 'search': search,
        if (bloodGroup != null && bloodGroup.isNotEmpty)
          'bloodGroup': bloodGroup,
      },
    );
    return _asList(res['data'], ['donors']);
  }

  Future<Map<String, dynamic>> updateDonorScreening(
    int userId,
    String status,
    String? notes,
  ) => client.patch(
    '/bloodbank/donors/$userId/screening',
    body: {
      'status': status,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    },
  );

  Future<List<CampEventModel>> getBloodBankCamps() async {
    final res = await client.get('/bloodbank/camps');
    return _asList(res['data'], [
      'camps',
    ]).map(CampEventModel.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> getBloodBankAuditTrail() async {
    final res = await client.get('/bloodbank/audit-trail');
    return _asList(res['data'], ['auditTrail', 'logs']);
  }

  String bloodBankAuditCsvUrl() =>
      '${client.baseUrl}/bloodbank/audit-trail?format=csv';

  Future<List<DemandForecastModel>> getBloodBankForecast({
    int horizonDays = 7,
  }) async {
    final res = await client.get(
      '/bloodbank/forecast',
      query: {'horizonDays': horizonDays},
    );
    return _asList(res['data'], [
      'forecasts',
      'predictions',
    ]).map(DemandForecastModel.fromJson).toList();
  }

  // ---------------- NGO WORKSPACE (/ngo/*) ----------------
  Future<Map<String, dynamic>> getNgoProfile() async {
    final res = await client.get('/ngo/profile');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateNgoProfile(Map<String, dynamic> body) =>
      client.put('/ngo/profile', body: body);

  Future<List<CampEventModel>> getNgoCamps() async {
    final res = await client.get('/ngo/camps');
    return _asList(res['data'], [
      'camps',
    ]).map(CampEventModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> updateNgoCamp(
    int campId,
    Map<String, dynamic> body,
  ) => client.patch('/ngo/camps/$campId', body: body);

  Future<Map<String, dynamic>> getNgoCampShare(int campId) async {
    final res = await client.get('/ngo/camps/$campId/share');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> notifyNgoCamp(
    int campId,
    Map<String, dynamic> body,
  ) => client.post('/ngo/camps/$campId/notify', body: body);

  Future<List<Map<String, dynamic>>> getNgoVolunteers(int campId) async {
    final res = await client.get('/ngo/camps/$campId/volunteers');
    return _asList(res['data'], ['volunteers']);
  }

  Future<Map<String, dynamic>> addNgoVolunteer(
    int campId,
    Map<String, dynamic> body,
  ) => client.post('/ngo/camps/$campId/volunteers', body: body);

  Future<Map<String, dynamic>> updateNgoVolunteer(
    int campId,
    int volunteerId,
    Map<String, dynamic> body,
  ) => client.patch('/ngo/camps/$campId/volunteers/$volunteerId', body: body);

  Future<void> removeNgoVolunteer(int campId, int volunteerId) =>
      client.delete('/ngo/camps/$campId/volunteers/$volunteerId');

  Future<List<Map<String, dynamic>>> getNgoCampDonors(int campId) async {
    final res = await client.get('/ngo/camps/$campId/donors');
    return _asList(res['data'], ['donors']);
  }

  Future<Map<String, dynamic>> addNgoCampDonor(
    int campId,
    Map<String, dynamic> body,
  ) => client.post('/ngo/camps/$campId/donors', body: body);

  Future<List<Map<String, dynamic>>> getNgoAttendance(int campId) async {
    final res = await client.get('/ngo/camps/$campId/attendance');
    return _asList(res['data'], ['attendance', 'records']);
  }

  Future<Map<String, dynamic>> checkInNgoAttendance(
    int campId,
    Map<String, dynamic> body,
  ) => client.post('/ngo/camps/$campId/attendance', body: body);

  Future<List<Map<String, dynamic>>> getNgoPartners() async {
    final res = await client.get('/ngo/partners');
    return _asList(res['data'], ['partners']);
  }

  Future<Map<String, dynamic>> addNgoPartner(Map<String, dynamic> body) =>
      client.post('/ngo/partners', body: body);

  Future<Map<String, dynamic>> updateNgoPartner(
    int partnerId,
    Map<String, dynamic> body,
  ) => client.patch('/ngo/partners/$partnerId', body: body);

  Future<Map<String, dynamic>> updateNgoCampTargets(
    int campId,
    Map<String, dynamic> body,
  ) => client.put('/ngo/camps/$campId/targets', body: body);

  Future<Map<String, dynamic>> getNgoCampProgress(int campId) async {
    final res = await client.get('/ngo/camps/$campId/progress');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getNgoAnalytics() async {
    final res = await client.get('/ngo/analytics');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getNgoReport() async {
    final res = await client.get('/ngo/report');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> issueVolunteerCertificate(
    int campId,
    int volunteerId,
  ) => client.post('/ngo/camps/$campId/volunteers/$volunteerId/certificate');

  Future<List<Map<String, dynamic>>> getNgoCampCertificates(int campId) async {
    final res = await client.get('/ngo/camps/$campId/certificates');
    return _asList(res['data'], ['certificates']);
  }

  Future<Map<String, dynamic>> verifyVolunteerCertificate(String code) async {
    final res = await client.get(
      '/certificates/volunteer/verify/$code',
      auth: false,
    );
    return _asMap(res['data']);
  }

  String volunteerCertificateDownloadUrl(String id) =>
      '${client.baseUrl}/certificates/volunteer/$id/download';

  Future<Map<String, dynamic>> getNgoFinances() async {
    final res = await client.get('/ngo/finances');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> addNgoFinanceEntry(Map<String, dynamic> body) =>
      client.post('/ngo/finances', body: body);

  // ---------------- ORGANIZATION WORKSPACE (/organization/*) ----------------
  Future<Map<String, dynamic>> getOrgProfile() async {
    final res = await client.get('/organization/profile');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateOrgProfile(Map<String, dynamic> body) =>
      client.put('/organization/profile', body: body);

  Future<List<Map<String, dynamic>>> getOrgMembers() async {
    final res = await client.get('/organization/members');
    return _asList(res['data'], ['members']);
  }

  Future<Map<String, dynamic>> addOrgMember(Map<String, dynamic> body) =>
      client.post('/organization/members', body: body);

  Future<Map<String, dynamic>> importOrgMembers(
    List<Map<String, dynamic>> members,
  ) => client.post('/organization/members/import', body: {'members': members});

  Future<Map<String, dynamic>> updateOrgMember(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/organization/members/$id', body: body);

  Future<List<Map<String, dynamic>>> getOrgCampaigns() async {
    final res = await client.get('/organization/campaigns');
    return _asList(res['data'], ['campaigns']);
  }

  Future<Map<String, dynamic>> createOrgCampaign(Map<String, dynamic> body) =>
      client.post('/organization/campaigns', body: body);

  Future<Map<String, dynamic>> updateOrgCampaign(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/organization/campaigns/$id', body: body);

  Future<List<Map<String, dynamic>>> getOrgPartners() async {
    final res = await client.get('/organization/partners');
    return _asList(res['data'], ['partners']);
  }

  Future<Map<String, dynamic>> addOrgPartner(Map<String, dynamic> body) =>
      client.post('/organization/partners', body: body);

  Future<Map<String, dynamic>> updateOrgPartner(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/organization/partners/$id', body: body);

  Future<List<Map<String, dynamic>>> getOrgCampaignParticipants(
    int campaignId,
  ) async {
    final res = await client.get(
      '/organization/campaigns/$campaignId/participants',
    );
    return _asList(res['data'], ['participants']);
  }

  Future<Map<String, dynamic>> recordOrgParticipation(
    int campaignId,
    Map<String, dynamic> body,
  ) => client.post(
    '/organization/campaigns/$campaignId/participation',
    body: body,
  );

  Future<Map<String, dynamic>> getOrgCampaignPerformance(int campaignId) async {
    final res = await client.get(
      '/organization/campaigns/$campaignId/performance',
    );
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> inviteOrgCampaignMembers(
    int campaignId,
    Map<String, dynamic> body,
  ) => client.post('/organization/campaigns/$campaignId/invite', body: body);

  Future<List<Map<String, dynamic>>> getOrgAnnouncements() async {
    final res = await client.get('/organization/announcements');
    return _asList(res['data'], ['announcements']);
  }

  Future<Map<String, dynamic>> createOrgAnnouncement(
    Map<String, dynamic> body,
  ) => client.post('/organization/announcements', body: body);

  Future<Map<String, dynamic>> getOrgReport({
    String? from,
    String? to,
    String format = 'json',
  }) async {
    final res = await client.get(
      '/organization/report',
      query: {
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        'format': format,
      },
    );
    return _asMap(res['data']);
  }

  String orgReportCsvUrl({String? from, String? to}) {
    final params = <String>['format=csv'];
    if (from != null && from.isNotEmpty) params.add('from=$from');
    if (to != null && to.isNotEmpty) params.add('to=$to');
    return '${client.baseUrl}/organization/report?${params.join('&')}';
  }

  Future<Map<String, dynamic>> issueOrgCertificates(
    int campaignId,
    Map<String, dynamic> body,
  ) => client.post(
    '/organization/campaigns/$campaignId/certificates',
    body: body,
  );

  Future<List<Map<String, dynamic>>> getOrgCertificates() async {
    final res = await client.get('/organization/certificates');
    return _asList(res['data'], ['certificates']);
  }

  Future<Map<String, dynamic>> verifyOrgCertificate(String code) async {
    final res = await client.get(
      '/certificates/organization/verify/$code',
      auth: false,
    );
    return _asMap(res['data']);
  }

  String orgCertificateDownloadUrl(String id) =>
      '${client.baseUrl}/certificates/organization/$id/download';

  // ---------------- CERTIFICATES ----------------
  Future<List<CertificateModel>> getUserCertificates(int userId) async {
    final res = await client.get('/certificates/user/$userId');
    return _asList(res['data'], [
      'certificates',
    ]).map(CertificateModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> generateCertificate({
    required int donationId,
    required int donorId,
  }) => client.post(
    '/certificates/generate',
    body: {'donationId': donationId, 'donorId': donorId},
  );

  Future<Map<String, dynamic>> reissueCertificate(String certificateId) =>
      client.post('/certificates/$certificateId/reissue');

  Future<Map<String, dynamic>> revokeCertificate(String certificateId) =>
      client.post('/certificates/$certificateId/revoke');

  Future<Map<String, dynamic>> verifyCertificateCode(String code) async {
    final res = await client.get('/certificates/verify/$code', auth: false);
    return _asMap(res['data']);
  }

  String certificateDownloadUrl(String certificateId) =>
      '${client.baseUrl}/certificates/$certificateId/download';

  // ---------------- DELIVERIES ----------------
  Future<List<DeliveryModel>> getDeliveries({String? status}) async {
    final res = await client.get('/deliveries', query: {'status': status});
    return _asList(res['data'], [
      'deliveries',
    ]).map(DeliveryModel.fromJson).toList();
  }

  Future<DeliveryModel> getDeliveryDetail(int id) async {
    final res = await client.get('/deliveries/$id');
    return DeliveryModel.fromJson(_asMap(res['data']));
  }

  Future<Map<String, dynamic>> createDelivery(Map<String, dynamic> body) =>
      client.post('/deliveries', body: body);

  Future<Map<String, dynamic>> updateDeliveryStatus(int id, String status) =>
      client.put('/deliveries/$id/status', body: {'status': status});

  Future<Map<String, dynamic>> postDeliveryLocation(
    int id,
    double lat,
    double lng,
  ) => client.post('/deliveries/$id/location', body: {'lat': lat, 'lng': lng});

  Future<Map<String, dynamic>?> getDeliveryLocation(int id) async {
    final res = await client.get('/deliveries/$id/location');
    final data = res['data'];
    if (data is Map<String, dynamic>) return data;
    return null;
  }

  Future<Map<String, dynamic>> postDeliveryTemperature(int id, double value) =>
      client.post('/deliveries/$id/temperature', body: {'value': value});

  // ---------------- BUSINESS & PROMO CODES ----------------
  Future<Map<String, dynamic>> createOffer(Map<String, dynamic> body) =>
      client.post('/offers', body: body);

  Future<List<Map<String, dynamic>>> getMyOffers() async {
    final res = await client.get('/offers/mine');
    return _asList(res['data'], ['offers']);
  }

  Future<Map<String, dynamic>> getOfferRedemptions(int offerId) =>
      client.get('/offers/$offerId/redemptions');

  Future<List<PromoCodeModel>> getMyPromoCodes() async {
    final res = await client.get('/promo-codes/mine');
    return _asList(res['data'], [
      'promoCodes',
      'codes',
    ]).map(PromoCodeModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> redeemPromoCode(String code) =>
      client.post('/promo-codes/${code.trim()}/redeem');

  // ---------------- AI ASSISTANT, KNOWLEDGE & FORECASTS ----------------
  Future<String> getDailyTip() async {
    final res = await client.get('/ai/tip', auth: false);
    return _asMap(res['data'])['tip'].toString();
  }

  Future<List<String>> getSuggestedQuestions() async {
    final res = await client.get('/ai/suggested-questions', auth: false);
    final raw = res['data'];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is Map && raw['questions'] is List) {
      return (raw['questions'] as List).map((e) => e.toString()).toList();
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> getKnowledgeCategories() async {
    final res = await client.get('/categories', auth: false);
    final raw = res['data'];
    if (raw is List) {
      return raw.map((e) {
        if (e is Map) return Map<String, dynamic>.from(e);
        return <String, dynamic>{'name': e.toString(), 'slug': e.toString()};
      }).toList();
    }
    return _asList(raw, ['categories']);
  }

  Future<List<Map<String, dynamic>>> searchKnowledge({
    String? query,
    String? category,
  }) async {
    final res = await client.get(
      '/search',
      query: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (category != null && category.isNotEmpty) 'category': category,
      },
      auth: false,
    );
    return _asList(res['data'], ['articles', 'results']);
  }

  Future<List<DemandForecastModel>> getForecasts({int horizonDays = 7}) async {
    final res = await client.get(
      '/forecasts',
      query: {'horizonDays': horizonDays},
    );
    return _asList(res['data'], [
      'forecasts',
      'predictions',
    ]).map(DemandForecastModel.fromJson).toList();
  }

  Future<List<AiConversationModel>> getConversations({
    bool includeArchived = false,
  }) async {
    final res = await client.get(
      '/ai/conversations',
      query: {'includeArchived': includeArchived, 'limit': 50},
    );
    return _asList(res['data'], [
      'conversations',
    ]).map(AiConversationModel.fromJson).toList();
  }

  Future<AiConversationModel> createConversation({String? title}) async {
    final res = await client.post(
      '/ai/conversations',
      body: {if (title != null && title.isNotEmpty) 'title': title},
    );
    final data = _asMap(res['data']);
    return AiConversationModel.fromJson(
      data['conversation'] is Map ? _asMap(data['conversation']) : data,
    );
  }

  Future<List<AiMessageModel>> getConversationMessages(
    int conversationId,
  ) async {
    final res = await client.get(
      '/ai/conversations/$conversationId',
      query: {'limit': 100},
    );
    return _asList(res['data'], [
      'messages',
    ]).map(AiMessageModel.fromJson).toList();
  }

  Future<Map<String, dynamic>> sendAiChat({
    required String message,
    int? conversationId,
    String? language,
    bool retry = false,
    bool authenticated = true,
  }) async {
    if (!authenticated) {
      return client.post(
        '/ai/chat',
        body: {'question': message, if (language != null) 'language': language},
        auth: false,
      );
    }
    return client.post(
      '/ai/chat',
      body: {
        if (!retry) 'message': message,
        if (conversationId != null) 'conversationId': conversationId,
        if (language != null) 'language': language,
        if (retry) 'retry': true,
      },
    );
  }

  Future<void> renameConversation(int id, String title) =>
      client.patch('/ai/conversations/$id', body: {'title': title});

  Future<void> archiveConversation(int id, bool archived) =>
      client.patch('/ai/conversations/$id', body: {'isArchived': archived});

  Future<void> deleteConversation(int id) =>
      client.delete('/ai/conversations/$id');

  Future<void> clearAiHistory() => client.delete('/ai/conversations');

  // ---------------- ADMIN & PLATFORM GOVERNANCE ----------------
  Future<Map<String, dynamic>> getAdminStats() async {
    final res = await client.get('/admin/stats');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getAdminOverviewAnalytics() async {
    final res = await client.get('/admin/overview');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getAdminDonorRetention() async {
    final res = await client.get('/admin/donor-retention');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getAdminRequestFulfillment() async {
    final res = await client.get('/admin/request-fulfillment');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getAdminInventoryAnalytics() async {
    final res = await client.get('/admin/blood-inventory');
    return _asMap(res['data']);
  }

  String adminExportCsvUrl() => '${client.baseUrl}/admin/export/csv';
  String adminExportPdfUrl() => '${client.baseUrl}/admin/export/pdf';

  Future<List<Map<String, dynamic>>> getAdminUsers({
    String? role,
    String? search,
  }) async {
    final res = await client.get(
      '/admin/users',
      query: {
        'role': role,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    return _asList(res['data'], ['users']);
  }

  Future<List<Map<String, dynamic>>> getPlatformUsers({
    String? role,
    String? status,
    String? search,
  }) async {
    final res = await client.get(
      '/admin/platform/users',
      query: {
        if (role != null && role.isNotEmpty) 'role': role,
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    return _asList(res['data'], ['users']);
  }

  Future<Map<String, dynamic>> setUserSuspension(
    int userId, {
    required bool suspend,
    String? reason,
  }) async {
    if (suspend) {
      try {
        return await client.put(
          '/admin/users/$userId/suspend',
          body: {'reason': reason ?? 'Administrative suspension'},
        );
      } catch (_) {
        return await client.patch(
          '/admin/platform/users/$userId/suspension',
          body: {
            'suspend': true,
            if (reason != null && reason.isNotEmpty) 'reason': reason,
          },
        );
      }
    } else {
      try {
        return await client.put('/admin/users/$userId/reactivate');
      } catch (_) {
        return await client.patch(
          '/admin/platform/users/$userId/suspension',
          body: {'suspend': false},
        );
      }
    }
  }

  Future<Map<String, dynamic>> updateAdminUserProfile(
    int userId,
    Map<String, dynamic> body,
  ) async {
    try {
      return await client.put('/admin/users/$userId', body: body);
    } catch (_) {
      try {
        return await client.patch('/admin/users/$userId', body: body);
      } catch (_) {
        return await client.patch('/admin/platform/users/$userId', body: body);
      }
    }
  }

  Future<Map<String, dynamic>> updateUserRole(int userId, String role) =>
      client.put('/admin/users/$userId/role', body: {'role': role});

  Future<List<Map<String, dynamic>>> getPendingApprovals(String type) async {
    // type: hospitals | ngos | blood-banks | organizations | businesses | offers
    final res = await client.get('/$type/admin/pending');
    return _asList(res['data'], [type, 'pending']);
  }

  Future<Map<String, dynamic>> getAdminEntityDetail(String type, int id) async {
    final res = await client.get('/$type/admin/$id');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> getAdminEntityDocument(
    String type,
    int id,
    int docId,
  ) async {
    final res = await client.get('/$type/admin/$id/documents/$docId');
    return _asMap(res['data']);
  }

  Future<void> suspendBloodBank(int id) =>
      client.put('/blood-banks/admin/$id/suspend');

  Future<void> approveEntity(String type, int id) {
    final action = (type == 'ngos' || type == 'organizations')
        ? 'verify'
        : 'approve';
    final path = type == 'offers'
        ? '/offers/$id/approve'
        : '/$type/admin/$id/$action';
    return client.put(path);
  }

  Future<void> rejectEntity(String type, int id, String reason) {
    final path = type == 'offers'
        ? '/offers/$id/reject'
        : '/$type/admin/$id/reject';
    return client.put(path, body: {'reason': reason});
  }

  Future<Map<String, dynamic>> overrideBloodRequestStatus(
    int requestId,
    String status,
    String? reason,
  ) => client.patch(
    '/admin/platform/blood-requests/$requestId/status',
    body: {
      'status': status,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    },
  );

  Future<Map<String, dynamic>> getAdminEmergencies() async {
    final res = await client.get('/admin/platform/emergencies');
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getAdminComplaints() async {
    final res = await client.get('/admin/platform/complaints');
    return _asList(res['data'], ['complaints', 'tickets']);
  }

  Future<Map<String, dynamic>> updateAdminComplaint(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/admin/platform/complaints/$id', body: body);

  Future<Map<String, dynamic>> replyAdminComplaint(int id, String message) =>
      client.post(
        '/admin/platform/complaints/$id/reply',
        body: {'message': message},
      );

  Future<Map<String, dynamic>> escalateAdminComplaint(int id, String reason) =>
      client.post(
        '/admin/platform/complaints/$id/escalate',
        body: {'reason': reason},
      );

  Future<List<Map<String, dynamic>>> getAdminEscalations() async {
    final res = await client.get('/admin/platform/escalations');
    return _asList(res['data'], ['escalations']);
  }

  Future<Map<String, dynamic>> resolveAdminEscalation(int id, String notes) =>
      client.post(
        '/admin/platform/escalations/$id/resolve',
        body: {'resolution': notes},
      );

  Future<Map<String, dynamic>> getAdminFeedbackSummary() async {
    final res = await client.get('/admin/platform/feedback-summary');
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getAdminCampaigns() async {
    final res = await client.get('/admin/platform/campaigns');
    return _asList(res['data'], ['campaigns', 'camps']);
  }

  Future<Map<String, dynamic>> approveCamp(int campId) =>
      client.put('/events/$campId/approve', body: {'action': 'APPROVE'});

  Future<List<Map<String, dynamic>>> getAdminTemplates() async {
    final res = await client.get('/admin/platform/templates');
    return _asList(res['data'], ['templates']);
  }

  Future<Map<String, dynamic>> createAdminTemplate(Map<String, dynamic> body) =>
      client.post('/admin/platform/templates', body: body);

  Future<Map<String, dynamic>> updateAdminTemplate(
    int id,
    Map<String, dynamic> body,
  ) => client.patch('/admin/platform/templates/$id', body: body);

  Future<void> deleteAdminTemplate(int id) =>
      client.delete('/admin/platform/templates/$id');

  Future<Map<String, dynamic>> getAdminPlatformSettings() async {
    final res = await client.get('/admin/platform/settings');
    return _asMap(res['data']);
  }

  Future<Map<String, dynamic>> updateAdminPlatformSettings(
    Map<String, dynamic> body,
  ) => client.put('/admin/platform/settings', body: body);

  Future<Map<String, dynamic>> getAdminPlatformHealth() async {
    final res = await client.get('/admin/platform/health');
    return _asMap(res['data']);
  }

  Future<List<DemandForecastModel>> runAdminForecast({
    int horizonDays = 7,
  }) async {
    final res = await client.post(
      '/admin/platform/forecast/run',
      body: {'horizonDays': horizonDays},
    );
    return _asList(res['data'], [
      'forecasts',
      'predictions',
    ]).map(DemandForecastModel.fromJson).toList();
  }

  Future<List<Map<String, dynamic>>> getAdminKnowledgeArticles() async {
    final res = await client.get('/admin/ai/knowledge/articles');
    return _asList(res['data'], ['articles']);
  }

  Future<Map<String, dynamic>> createAdminKnowledgeArticle(
    Map<String, dynamic> body,
  ) => client.post('/admin/ai/knowledge/articles', body: body);

  Future<Map<String, dynamic>> updateAdminKnowledgeArticle(
    int id,
    Map<String, dynamic> body,
  ) => client.put('/admin/ai/knowledge/articles/$id', body: body);

  Future<void> deleteAdminKnowledgeArticle(int id) =>
      client.delete('/admin/ai/knowledge/articles/$id');

  Future<List<Map<String, dynamic>>> getAuditLogs() async {
    final res = await client.get('/admin/audit-logs');
    return _asList(res['data'], ['logs']);
  }

  Future<Map<String, dynamic>> getEmailStatus() async {
    final res = await client.get('/email/status');
    return _asMap(res['data']);
  }

  Future<List<Map<String, dynamic>>> getEmailLogs() async {
    final res = await client.get('/email/logs');
    return _asList(res['data'], ['logs']);
  }

  Future<Map<String, dynamic>> unsubscribeEmail(String email) =>
      client.post('/email/unsubscribe', body: {'email': email});
}

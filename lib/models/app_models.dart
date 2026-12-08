class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, String> fieldErrors;

  ApiException({
    required this.statusCode,
    required this.message,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}

class UserProfile {
  final int userId;
  final String fullName;
  final String email;
  final String role;
  final int? roleId;
  final String? mobile;
  final String? bloodGroup;
  final bool availableToDonate;
  final bool isEmailVerified;
  final String? verificationStatus;
  final String? organizationName;
  final String? district;
  final String? province;
  final String? municipality;
  final int? ward;
  final String? address;
  final String? gender;
  final DateTime? dateOfBirth;
  final DateTime? lastDonationDate;
  final DateTime? nextEligibleDate;
  final int totalDonations;
  final String? photoUrl;
  final double? gpsLat;
  final double? gpsLng;

  const UserProfile({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.role,
    this.roleId,
    this.mobile,
    this.bloodGroup,
    this.availableToDonate = false,
    this.isEmailVerified = false,
    this.verificationStatus,
    this.organizationName,
    this.district,
    this.province,
    this.municipality,
    this.ward,
    this.address,
    this.gender,
    this.dateOfBirth,
    this.lastDonationDate,
    this.nextEligibleDate,
    this.totalDonations = 0,
    this.photoUrl,
    this.gpsLat,
    this.gpsLng,
  });

  bool get isLimitedAccount =>
      (role == 'NGO' || role == 'ORGANIZATION') &&
      verificationStatus != 'VERIFIED';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) =>
        v == null || v.toString().isEmpty ? null : DateTime.tryParse(v.toString());

    bool parseBool(dynamic v) => v == true || v == 1 || v == '1';

    double? lat = _asDoubleNullable(json['gpsLat'] ?? json['gps_lat']);
    double? lng = _asDoubleNullable(json['gpsLng'] ?? json['gps_lng']);
    if ((lat == null || lng == null) && json['gps'] is String) {
      final parts = (json['gps'] as String).split(',');
      if (parts.length == 2) {
        lat ??= _asDoubleNullable(parts[0].trim());
        lng ??= _asDoubleNullable(parts[1].trim());
      }
    }

    return UserProfile(
      userId: _asInt(json['userId'] ?? json['user_id'] ?? json['id']),
      fullName: (json['fullName'] ?? json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? json['role_name'] ?? 'CUSTOMER')
          .toString()
          .toUpperCase(),
      roleId: json['roleId'] != null ? _asInt(json['roleId']) : null,
      mobile: json['mobile']?.toString(),
      bloodGroup: (json['bloodGroup'] ?? json['blood_group'])?.toString(),
      availableToDonate:
          parseBool(json['availableToDonate'] ?? json['available_to_donate']),
      isEmailVerified:
          parseBool(json['isEmailVerified'] ?? json['is_email_verified']),
      verificationStatus:
          (json['verificationStatus'] ?? json['verification_status'])?.toString(),
      organizationName:
          (json['organizationName'] ?? json['organization_name'])?.toString(),
      district: json['district']?.toString(),
      province: json['province']?.toString(),
      municipality: json['municipality']?.toString(),
      ward: json['ward'] != null ? _asInt(json['ward']) : null,
      address: json['address']?.toString(),
      gender: json['gender']?.toString(),
      dateOfBirth: parseDate(json['dateOfBirth'] ?? json['date_of_birth']),
      lastDonationDate:
          parseDate(json['lastDonationDate'] ?? json['last_donation_date']),
      nextEligibleDate:
          parseDate(json['nextEligibleDate'] ?? json['next_eligible_date']),
      totalDonations: _asInt(json['totalDonations'] ?? json['total_donations']),
      photoUrl: (json['photoUrl'] ?? json['photo_url'])?.toString(),
      gpsLat: lat,
      gpsLng: lng,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'fullName': fullName,
        'email': email,
        'role': role,
        'roleId': roleId,
        'mobile': mobile,
        'bloodGroup': bloodGroup,
        'availableToDonate': availableToDonate,
        'isEmailVerified': isEmailVerified,
        'verificationStatus': verificationStatus,
        'organizationName': organizationName,
        'district': district,
        'province': province,
        'municipality': municipality,
        'ward': ward,
        'address': address,
        'gender': gender,
        'dateOfBirth': dateOfBirth?.toIso8601String(),
        'lastDonationDate': lastDonationDate?.toIso8601String(),
        'nextEligibleDate': nextEligibleDate?.toIso8601String(),
        'totalDonations': totalDonations,
        'photoUrl': photoUrl,
        'gpsLat': gpsLat,
        'gpsLng': gpsLng,
      };
}

class LocationItem {
  final int id;
  final String name;
  final String? type;
  final int? wardCount;

  const LocationItem({
    required this.id,
    required this.name,
    this.type,
    this.wardCount,
  });

  factory LocationItem.fromJson(Map<String, dynamic> json) => LocationItem(
        id: _asInt(json['id']),
        name: (json['name'] ?? '').toString(),
        type: json['type']?.toString(),
        wardCount:
            json['ward_count'] != null ? _asInt(json['ward_count']) : null,
      );

  @override
  String toString() => type != null ? '$name ($type)' : name;
}

class BloodRequestModel {
  final int id;
  final String patientName;
  final String bloodGroup;
  final String component;
  final int unitsRequested;
  final int? hospitalId;
  final String? hospitalName;
  final String priority;
  final String status;
  final String? contact;
  final String? requiredDate;
  final String? notes;
  final double? latitude;
  final double? longitude;
  final String? createdAt;

  const BloodRequestModel({
    required this.id,
    required this.patientName,
    required this.bloodGroup,
    required this.component,
    required this.unitsRequested,
    this.hospitalId,
    this.hospitalName,
    required this.priority,
    required this.status,
    this.contact,
    this.requiredDate,
    this.notes,
    this.latitude,
    this.longitude,
    this.createdAt,
  });

  factory BloodRequestModel.fromJson(Map<String, dynamic> json) =>
      BloodRequestModel(
        id: _asInt(json['request_id'] ?? json['requestId'] ?? json['id']),
        patientName: (json['patient_name'] ?? json['patientName'] ?? 'Patient')
            .toString(),
        bloodGroup:
            (json['blood_group'] ?? json['bloodGroup'] ?? '').toString(),
        component: (json['component'] ?? 'Whole Blood').toString(),
        unitsRequested: _asInt(
            json['units_requested'] ?? json['unitsRequested'] ?? json['units'],
            fallback: 1),
        hospitalId: json['hospital_id'] != null
            ? _asInt(json['hospital_id'])
            : (json['hospitalId'] != null ? _asInt(json['hospitalId']) : null),
        hospitalName:
            (json['hospital_name'] ?? json['hospitalName'])?.toString(),
        priority: (json['priority'] ?? 'NORMAL').toString(),
        status: (json['status'] ?? 'PENDING').toString(),
        contact: json['contact']?.toString(),
        requiredDate:
            (json['required_date'] ?? json['requiredDate'])?.toString(),
        notes: json['notes']?.toString(),
        latitude: _asDoubleNullable(
            json['location_latitude'] ?? json['latitude'] ?? json['lat']),
        longitude: _asDoubleNullable(
            json['location_longitude'] ?? json['longitude'] ?? json['lng']),
        createdAt: (json['created_at'] ?? json['createdAt'])?.toString(),
      );
}

class DonationRecord {
  final int id;
  final int? requestId;
  final int? hospitalOrgId;
  final String bloodGroup;
  final String component;
  final int units;
  final String? donationDate;
  final String status;
  final String? notes;

  const DonationRecord({
    required this.id,
    this.requestId,
    this.hospitalOrgId,
    required this.bloodGroup,
    required this.component,
    required this.units,
    this.donationDate,
    required this.status,
    this.notes,
  });

  factory DonationRecord.fromJson(Map<String, dynamic> json) => DonationRecord(
        id: _asInt(json['donation_id'] ?? json['donationId'] ?? json['id']),
        requestId: json['request_id'] != null
            ? _asInt(json['request_id'])
            : null,
        hospitalOrgId: json['hospital_org_id'] != null
            ? _asInt(json['hospital_org_id'])
            : null,
        bloodGroup:
            (json['blood_group'] ?? json['bloodGroup'] ?? '-').toString(),
        component: (json['component'] ?? 'Whole Blood').toString(),
        units: _asInt(json['units'], fallback: 1),
        donationDate:
            (json['donation_date'] ?? json['donationDate'])?.toString(),
        status: (json['status'] ?? 'SCHEDULED').toString(),
        notes: json['notes']?.toString(),
      );
}

class CampEventModel {
  final int id;
  final String title;
  final String? description;
  final String category;
  final String? date;
  final String? startTime;
  final String? endTime;
  final String? venue;
  final String? address;
  final String? district;
  final String? organizer;
  final String? contactPerson;
  final String? contactPhone;
  final String? bannerUrl;
  final double? latitude;
  final double? longitude;
  final String status;
  final bool isJoined;

  const CampEventModel({
    required this.id,
    required this.title,
    this.description,
    this.category = 'CAMP',
    this.date,
    this.startTime,
    this.endTime,
    this.venue,
    this.address,
    this.district,
    this.organizer,
    this.contactPerson,
    this.contactPhone,
    this.bannerUrl,
    this.latitude,
    this.longitude,
    this.status = 'PUBLISHED',
    this.isJoined = false,
  });

  factory CampEventModel.fromJson(Map<String, dynamic> json) {
    double? lat = _asDoubleNullable(json['latitude'] ?? json['lat']);
    double? lng = _asDoubleNullable(json['longitude'] ?? json['lng']);
    final gpsRaw = (json['gps'] ?? json['GPS'])?.toString();
    if ((lat == null || lng == null) &&
        gpsRaw != null &&
        gpsRaw.contains(',')) {
      final parts = gpsRaw.split(',');
      if (parts.length == 2) {
        lat ??= _asDoubleNullable(parts[0].trim());
        lng ??= _asDoubleNullable(parts[1].trim());
      }
    }
    return CampEventModel(
      id: _asInt(json['event_id'] ?? json['camp_id'] ?? json['id']),
      title: (json['title'] ?? 'Donation Camp').toString(),
      description: json['description']?.toString(),
      category: (json['category'] ?? 'CAMP').toString(),
      date: (json['date'] ?? json['camp_date'] ?? json['event_date'])?.toString(),
      startTime: (json['start_time'] ?? json['startTime'])?.toString(),
      endTime: (json['end_time'] ?? json['endTime'])?.toString(),
      venue: json['venue']?.toString(),
      address: json['address']?.toString(),
      district: json['district']?.toString(),
      organizer: json['organizer']?.toString(),
      contactPerson:
          (json['contact_person'] ?? json['contactPerson'])?.toString(),
      contactPhone:
          (json['contact_phone'] ?? json['contactPhone'])?.toString(),
      bannerUrl: (json['banner_url'] ?? json['bannerUrl'])?.toString(),
      latitude: lat,
      longitude: lng,
      status: (json['status'] ?? 'PUBLISHED').toString(),
      isJoined: json['is_joined'] == true ||
          json['is_joined'] == 1 ||
          json['isRegistered'] == true,
    );
  }
}

class DonorMatchModel {
  final int matchId;
  final int requestId;
  final int userId;
  final String component;
  final int units;
  final String hospital;
  final String location;
  final String urgency;
  final String status;
  final bool responded;
  final bool declined;
  final String? patientName;
  final String? bloodGroup;
  final String? donorName;
  final String? donorBloodGroup;
  final String? donorMobile;
  final String? donorDistrict;
  final String? requesterContact;
  final String? requiredDate;
  final String? createdAt;

  const DonorMatchModel({
    required this.matchId,
    required this.requestId,
    required this.userId,
    required this.component,
    required this.units,
    required this.hospital,
    required this.location,
    required this.urgency,
    required this.status,
    this.responded = false,
    this.declined = false,
    this.patientName,
    this.bloodGroup,
    this.donorName,
    this.donorBloodGroup,
    this.donorMobile,
    this.donorDistrict,
    this.requesterContact,
    this.requiredDate,
    this.createdAt,
  });

  factory DonorMatchModel.fromJson(Map<String, dynamic> json) => DonorMatchModel(
        matchId: _asInt(json['match_id'] ?? json['id']),
        requestId: _asInt(json['request_id'] ?? json['requestId']),
        userId: _asInt(json['user_id'] ?? json['userId']),
        component: (json['component'] ?? 'Whole Blood').toString(),
        units: _asInt(json['units'], fallback: 1),
        hospital: (json['hospital'] ?? json['hospital_name'] ?? 'Medical Center')
            .toString(),
        location: (json['location'] ?? '').toString(),
        urgency: (json['urgency'] ?? 'NORMAL').toString(),
        status: (json['status'] ?? 'SEARCHING_DONORS').toString(),
        responded: json['responded'] == 1 || json['responded'] == true,
        declined: json['declined'] == 1 || json['declined'] == true,
        patientName:
            (json['patient_name'] ?? json['patientName'])?.toString(),
        bloodGroup:
            (json['blood_group'] ?? json['bloodGroup'])?.toString(),
        donorName: (json['donor_name'] ?? json['donorName'])?.toString(),
        donorBloodGroup:
            (json['donor_blood_group'] ?? json['donorBloodGroup'])?.toString(),
        donorMobile: (json['donor_mobile'] ?? json['donorMobile'])?.toString(),
        donorDistrict:
            (json['donor_district'] ?? json['donorDistrict'])?.toString(),
        requesterContact:
            (json['requester_contact'] ?? json['contact'])?.toString(),
        requiredDate:
            (json['required_date'] ?? json['requiredDate'])?.toString(),
        createdAt: (json['created_at'] ?? json['createdAt'])?.toString(),
      );
}

class SmartDonorMatchModel {
  final int userId;
  final String fullName;
  final String bloodGroup;
  final double? distanceKm;
  final double score;
  final double? responseRate;
  final String? district;
  final Map<String, dynamic> scoreBreakdown;

  const SmartDonorMatchModel({
    required this.userId,
    required this.fullName,
    required this.bloodGroup,
    this.distanceKm,
    required this.score,
    this.responseRate,
    this.district,
    this.scoreBreakdown = const {},
  });

  factory SmartDonorMatchModel.fromJson(Map<String, dynamic> json) =>
      SmartDonorMatchModel(
        userId: _asInt(json['userId'] ?? json['user_id'] ?? json['id']),
        fullName: (json['fullName'] ?? json['full_name'] ?? 'Donor').toString(),
        bloodGroup:
            (json['bloodGroup'] ?? json['blood_group'] ?? 'O+').toString(),
        distanceKm:
            _asDoubleNullable(json['distanceKm'] ?? json['distance_km']),
        score: _asDoubleNullable(json['score'] ?? json['matchScore']) ?? 0,
        responseRate:
            _asDoubleNullable(json['responseRate'] ?? json['response_rate']),
        district: json['district']?.toString(),
        scoreBreakdown: json['scoreBreakdown'] is Map
            ? Map<String, dynamic>.from(json['scoreBreakdown'] as Map)
            : (json['breakdown'] is Map
                ? Map<String, dynamic>.from(json['breakdown'] as Map)
                : const {}),
      );
}

class DemandForecastModel {
  final String bloodGroup;
  final String component;
  final int horizonDays;
  final double projectedDemand;
  final double currentSupply;
  final double projectedDeficit;
  final String? confidence;
  final String? basis;

  const DemandForecastModel({
    required this.bloodGroup,
    this.component = 'Whole Blood',
    this.horizonDays = 7,
    required this.projectedDemand,
    required this.currentSupply,
    required this.projectedDeficit,
    this.confidence,
    this.basis,
  });

  factory DemandForecastModel.fromJson(Map<String, dynamic> json) {
    final demand = _asDoubleNullable(
            json['projectedDemand'] ?? json['projected_demand']) ??
        0;
    final supply = _asDoubleNullable(json['currentSupply'] ??
            json['current_supply'] ??
            json['shelfSupply'] ??
            json['availableUnits']) ??
        0;
    final deficit = _asDoubleNullable(
            json['projectedDeficit'] ?? json['projected_deficit'] ?? json['deficit']) ??
        (demand - supply > 0 ? demand - supply : 0);
    return DemandForecastModel(
      bloodGroup: (json['bloodGroup'] ?? json['blood_group'] ?? 'O+').toString(),
      component: (json['component'] ?? 'Whole Blood').toString(),
      horizonDays:
          _asInt(json['horizonDays'] ?? json['horizon_days'], fallback: 7),
      projectedDemand: demand,
      currentSupply: supply,
      projectedDeficit: deficit,
      confidence: json['confidence']?.toString(),
      basis: json['basis']?.toString(),
    );
  }
}

class BroadcastAlertModel {
  final int id;
  final int? requestId;
  final String bloodGroup;
  final String component;
  final int unitsNeeded;
  final String hospitalName;
  final String? urgency;
  final int radiusKm;
  final String status;
  final String? myResponse;
  final int acceptedCount;
  final int reachedCount;
  final String? createdAt;

  const BroadcastAlertModel({
    required this.id,
    this.requestId,
    required this.bloodGroup,
    this.component = 'Whole Blood',
    this.unitsNeeded = 1,
    required this.hospitalName,
    this.urgency,
    this.radiusKm = 25,
    this.status = 'ACTIVE',
    this.myResponse,
    this.acceptedCount = 0,
    this.reachedCount = 0,
    this.createdAt,
  });

  factory BroadcastAlertModel.fromJson(Map<String, dynamic> json) =>
      BroadcastAlertModel(
        id: _asInt(json['id'] ?? json['broadcast_id']),
        requestId: json['request_id'] != null
            ? _asInt(json['request_id'])
            : (json['requestId'] != null ? _asInt(json['requestId']) : null),
        bloodGroup:
            (json['bloodGroup'] ?? json['blood_group'] ?? 'O+').toString(),
        component: (json['component'] ?? 'Whole Blood').toString(),
        unitsNeeded:
            _asInt(json['unitsNeeded'] ?? json['units'], fallback: 1),
        hospitalName: (json['hospitalName'] ??
                json['hospital_name'] ??
                json['hospital'] ??
                'Hospital')
            .toString(),
        urgency: (json['urgency'] ?? json['priority'])?.toString(),
        radiusKm:
            _asInt(json['radiusKm'] ?? json['radius_km'], fallback: 25),
        status: (json['status'] ?? 'ACTIVE').toString(),
        myResponse:
            (json['myResponse'] ?? json['my_response'] ?? json['response'])
                ?.toString(),
        acceptedCount:
            _asInt(json['acceptedCount'] ?? json['accepted_count']),
        reachedCount:
            _asInt(json['reachedCount'] ?? json['reached_count']),
        createdAt: (json['createdAt'] ?? json['created_at'])?.toString(),
      );
}

class AvailabilityItem {
  final int bloodBankId;
  final String name;
  final String? facilityType;
  final String? bloodGroup;
  final String? component;
  final int availableUnits;
  final bool isSurplus;
  final String? district;
  final String? phone;
  final String? address;
  final double? distanceKm;
  final double? latitude;
  final double? longitude;
  final String? lastUpdate;

  const AvailabilityItem({
    required this.bloodBankId,
    required this.name,
    this.facilityType,
    this.bloodGroup,
    this.component,
    required this.availableUnits,
    this.isSurplus = false,
    this.district,
    this.phone,
    this.address,
    this.distanceKm,
    this.latitude,
    this.longitude,
    this.lastUpdate,
  });

  factory AvailabilityItem.fromJson(Map<String, dynamic> json) =>
      AvailabilityItem(
        bloodBankId: _asInt(json['blood_bank_id'] ??
            json['facilityId'] ??
            json['hospital_id'] ??
            json['id']),
        name: (json['name'] ??
                json['facilityName'] ??
                json['blood_bank_name'] ??
                'Blood Bank')
            .toString(),
        facilityType:
            (json['facilityType'] ?? json['facility_type'])?.toString(),
        bloodGroup: (json['blood_group'] ?? json['bloodGroup'])?.toString(),
        component: json['component']?.toString(),
        availableUnits: _asInt(json['available_units'] ??
            json['availableUnits'] ??
            json['available'] ??
            json['units']),
        isSurplus: json['surplus'] == true || json['isSurplus'] == true,
        district: json['district']?.toString(),
        phone: (json['phone'] ?? json['emergency_phone'])?.toString(),
        address: (json['address'] ?? json['street'])?.toString(),
        distanceKm:
            _asDoubleNullable(json['distanceKm'] ?? json['distance_km']),
        latitude: _asDoubleNullable(json['latitude'] ?? json['lat']),
        longitude:
            _asDoubleNullable(json['longitude'] ?? json['lon'] ?? json['lng']),
        lastUpdate: (json['lastUpdate'] ?? json['last_update'])?.toString(),
      );
}

class CertificateModel {
  final String certificateId;
  final String donorName;
  final String bloodGroup;
  final String? donationDate;
  final String? issuedDate;
  final String? verificationCode;
  final bool revoked;

  const CertificateModel({
    required this.certificateId,
    required this.donorName,
    required this.bloodGroup,
    this.donationDate,
    this.issuedDate,
    this.verificationCode,
    this.revoked = false,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) =>
      CertificateModel(
        certificateId:
            (json['certificate_id'] ?? json['id'] ?? '').toString(),
        donorName: (json['donor_name'] ?? json['donorName'] ?? '').toString(),
        bloodGroup:
            (json['blood_group'] ?? json['bloodGroup'] ?? '').toString(),
        donationDate:
            (json['donation_date'] ?? json['donationDate'])?.toString(),
        issuedDate: (json['issued_date'] ?? json['issuedDate'])?.toString(),
        verificationCode:
            (json['verification_code'] ?? json['verificationCode'])?.toString(),
        revoked: json['revoked'] == 1 || json['revoked'] == true,
      );
}

class RewardModel {
  final int rewardId;
  final String name;
  final String? description;
  final String? value;
  final int donationsRequired;
  final bool earned;
  final bool claimed;

  const RewardModel({
    required this.rewardId,
    required this.name,
    this.description,
    this.value,
    required this.donationsRequired,
    required this.earned,
    required this.claimed,
  });

  factory RewardModel.fromJson(Map<String, dynamic> json) => RewardModel(
        rewardId: _asInt(json['reward_id'] ?? json['id']),
        name: (json['name'] ?? 'Reward').toString(),
        description: json['description']?.toString(),
        value: json['value']?.toString(),
        donationsRequired: _asInt(
            json['donations_required'] ?? json['donationsRequired'],
            fallback: 1),
        earned: json['earned'] == true,
        claimed: json['claimed'] == true,
      );
}

class PromoCodeModel {
  final String code;
  final String status;
  final String? title;
  final String? discount;
  final String? expiry;
  final String? terms;
  final String? business;

  const PromoCodeModel({
    required this.code,
    required this.status,
    this.title,
    this.discount,
    this.expiry,
    this.terms,
    this.business,
  });

  factory PromoCodeModel.fromJson(Map<String, dynamic> json) => PromoCodeModel(
        code: (json['code'] ?? '').toString(),
        status: (json['status'] ?? 'ISSUED').toString(),
        title: json['title']?.toString(),
        discount: json['discount']?.toString(),
        expiry: json['expiry']?.toString(),
        terms: json['terms']?.toString(),
        business: json['business']?.toString(),
      );
}

class NotificationItem {
  final int id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final String? createdAt;

  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) =>
      NotificationItem(
        id: _asInt(json['notification_id'] ?? json['id']),
        type: (json['type'] ?? 'SYSTEM').toString(),
        title: (json['title'] ?? 'Notification').toString(),
        body: (json['body'] ?? '').toString(),
        isRead: json['is_read'] == 1 ||
            json['is_read'] == true ||
            json['isRead'] == true,
        createdAt: (json['created_at'] ?? json['createdAt'])?.toString(),
      );
}

class DeliveryModel {
  final int id;
  final int? requestId;
  final int? bloodBankId;
  final String? bloodBankName;
  final String? driverName;
  final String? driverPhone;
  final String status;
  final String? deliveryCode;
  final String? eta;
  final double? pickupLat;
  final double? pickupLng;
  final double? dropLat;
  final double? dropLng;
  final List<dynamic> temperatureLog;

  const DeliveryModel({
    required this.id,
    this.requestId,
    this.bloodBankId,
    this.bloodBankName,
    this.driverName,
    this.driverPhone,
    required this.status,
    this.deliveryCode,
    this.eta,
    this.pickupLat,
    this.pickupLng,
    this.dropLat,
    this.dropLng,
    this.temperatureLog = const [],
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> json) => DeliveryModel(
        id: _asInt(json['id']),
        requestId:
            json['request_id'] != null ? _asInt(json['request_id']) : null,
        bloodBankId: json['blood_bank_id'] != null
            ? _asInt(json['blood_bank_id'])
            : null,
        bloodBankName: json['blood_bank_name']?.toString(),
        driverName: json['driver_name']?.toString(),
        driverPhone: json['driver_phone']?.toString(),
        status: (json['status'] ?? 'ASSIGNED').toString(),
        deliveryCode: json['delivery_code']?.toString(),
        eta: json['eta']?.toString(),
        pickupLat: _asDoubleNullable(json['pickup_lat']),
        pickupLng: _asDoubleNullable(json['pickup_lng']),
        dropLat: _asDoubleNullable(json['drop_lat']),
        dropLng: _asDoubleNullable(json['drop_lng']),
        temperatureLog: json['temperature_log'] is List
            ? List<dynamic>.from(json['temperature_log'] as List)
            : const [],
      );
}

class AiConversationModel {
  final int conversationId;
  final String title;
  final bool isArchived;
  final int messageCount;
  final String? lastMessage;
  final String? updatedAt;

  const AiConversationModel({
    required this.conversationId,
    required this.title,
    this.isArchived = false,
    this.messageCount = 0,
    this.lastMessage,
    this.updatedAt,
  });

  factory AiConversationModel.fromJson(Map<String, dynamic> json) =>
      AiConversationModel(
        conversationId:
            _asInt(json['conversationId'] ?? json['conversation_id']),
        title: (json['title'] ?? 'New chat').toString(),
        isArchived: json['isArchived'] == true || json['is_archived'] == 1,
        messageCount: _asInt(json['messageCount'] ?? json['message_count']),
        lastMessage: (json['lastMessage'] ?? json['last_message'])?.toString(),
        updatedAt: (json['updatedAt'] ?? json['updated_at'])?.toString(),
      );
}

class AiMessageModel {
  final int? messageId;
  final String sender;
  final String content;
  final String status;
  final String? modelName;
  final String? createdAt;

  const AiMessageModel({
    this.messageId,
    required this.sender,
    required this.content,
    this.status = 'SUCCESS',
    this.modelName,
    this.createdAt,
  });

  bool get isUser => sender.toUpperCase() == 'USER';
  bool get isFailed => status.toUpperCase() == 'FAILED';

  factory AiMessageModel.fromJson(Map<String, dynamic> json) => AiMessageModel(
        messageId: json['messageId'] != null
            ? _asInt(json['messageId'])
            : (json['message_id'] != null ? _asInt(json['message_id']) : null),
        sender: (json['sender'] ?? 'AI').toString(),
        content: (json['messageContent'] ??
                json['message_content'] ??
                json['content'] ??
                '')
            .toString(),
        status:
            (json['messageStatus'] ?? json['message_status'] ?? 'SUCCESS')
                .toString(),
        modelName: (json['modelName'] ?? json['model_name'])?.toString(),
        createdAt: (json['createdAt'] ?? json['created_at'])?.toString(),
      );
}

int _asInt(dynamic v, {int fallback = 0}) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

double? _asDoubleNullable(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'eblood_api.dart';

class LocaleState extends ChangeNotifier {
  static const String _prefKey = 'eblood_locale';
  static const String _dateModeKey = 'eblood_date_mode';

  Locale _locale = const Locale('en');
  String _dateFormatMode = 'AD'; // AD | BS
  Map<String, String> _remoteTranslations = const {};

  Locale get locale => _locale;
  bool get isNepali => _locale.languageCode == 'ne';
  String get dateFormatMode => _dateFormatMode;
  bool get isBsDates => _dateFormatMode == 'BS';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_prefKey);
    if (code == 'ne' || code == 'en') {
      _locale = Locale(code!);
    }
    _dateFormatMode = prefs.getString(_dateModeKey) ?? 'AD';
    notifyListeners();
  }

  Future<void> syncServerTranslations(EBloodApi api) async {
    try {
      final map = await api.getTranslations(_locale.languageCode);
      if (map.isNotEmpty) {
        _remoteTranslations = map;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setLanguage(String code, {EBloodApi? api}) async {
    if (code != 'en' && code != 'ne') return;
    _locale = Locale(code);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, code);
    notifyListeners();
    if (api != null) {
      try {
        await api.postLocalizationPreferences(
          language: code,
          dateFormat: _dateFormatMode,
        );
        await syncServerTranslations(api);
      } catch (_) {}
    }
  }

  Future<void> setDateFormatMode(String mode, {EBloodApi? api}) async {
    if (mode != 'AD' && mode != 'BS') return;
    _dateFormatMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dateModeKey, mode);
    notifyListeners();
    if (api != null) {
      try {
        await api.postLocalizationPreferences(
          language: _locale.languageCode,
          dateFormat: mode,
        );
      } catch (_) {}
    }
  }

  Future<void> toggle({EBloodApi? api}) =>
      setLanguage(isNepali ? 'en' : 'ne', api: api);

  String t(String key) {
    if (_remoteTranslations.containsKey(key)) {
      return _remoteTranslations[key]!;
    }
    final map = isNepali ? _ne : _en;
    return map[key] ?? _en[key] ?? key;
  }

  /// Lightweight deterministic AD -> BS approximate converter for display
  /// when the backend `/localization/convert` call isn't invoked.
  static String formatAdAsApproxBs(DateTime dt) {
    int bsYear = dt.year + 56;
    int bsMonth = dt.month + 8;
    int bsDay = dt.day + 16;
    if (bsDay > 30) {
      bsDay -= 30;
      bsMonth += 1;
    }
    if (bsMonth > 12) {
      bsMonth -= 12;
      bsYear += 1;
    }
    const months = [
      'Baisakh',
      'Jestha',
      'Ashadh',
      'Shrawan',
      'Bhadra',
      'Ashwin',
      'Kartik',
      'Mangsir',
      'Poush',
      'Magh',
      'Falgun',
      'Chaitra',
    ];
    return '$bsYear ${months[(bsMonth - 1).clamp(0, 11)]} $bsDay BS';
  }

  String formatDateLabel(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final clean = iso.split('T').first;
    final parsed = DateTime.tryParse(clean);
    if (parsed == null) return clean;
    if (isBsDates) return formatAdAsApproxBs(parsed);
    return clean;
  }

  static const Map<String, String> _en = {
    'app_name': 'eBlood',
    'tagline': 'Connecting hearts. Saving lives.',
    'login': 'Login',
    'register': 'Register',
    'logout': 'Logout',
    'home': 'Home',
    'explore': 'Explore',
    'donate': 'Donate',
    'alerts': 'Alerts',
    'profile': 'Profile',
    'availability': 'Blood Stock',
    'requests': 'Requests',
    'camps': 'Camps',
    'ai_assistant': 'eBlood AI',
    'sos': 'SOS Blood',
    'donor_id': 'Donor ID',
    'certificates': 'Certificates',
    'rewards': 'Rewards',
    'notifications': 'Notifications',
    'deliveries': 'Deliveries',
    'map_explorer': 'Explorer',
    'support': 'Support Centre',
    'settings': 'Settings & Accessibility',
    'admin_verify_title': 'Admin Verification',
    'admin_otp_label': '6-Digit Login Code',
    'admin_verify_btn': 'Verify & Open Console',
    'admin_resend': 'Resend Code',
    'admin_resend_wait': 'Resend in',
    'admin_back_login': 'Back to Login',
    'admin_otp_sent': 'A 6-digit security code was sent to:',
    'admin_expires': 'Expires',
    'admin_attempts_left': 'Attempts left',
    'admin_otp_expired': 'This code has expired. Resend a new code to continue.',
    'admin_otp_too_many': 'Too many wrong attempts. Resend a new code to continue.',
    'admin_otp_incomplete': 'Enter the full 6-digit code.',
    'cred_verify_title': 'Verify Your Identity',
    'cred_verify_btn': 'Verify Code',
    'cred_resend': 'Resend OTP',
    'cred_code_expiry': 'Code Expiry',
    'cred_proceed_login': 'Proceed to Login',
    'cred_updated': 'Credentials Updated!',
    'cred_otp_label': '6-Digit Verification Code',
  };

  static const Map<String, String> _ne = {
    'app_name': 'ई-ब्लड',
    'tagline': 'हृदय जोड्दै, जीवन बचाउँदै।',
    'login': 'लगइन',
    'register': 'दर्ता गर्नुहोस्',
    'logout': 'लगआउट',
    'home': 'गृहपृष्ठ',
    'explore': 'खोज्नुहोस्',
    'donate': 'रक्तदान',
    'alerts': 'सूचना',
    'profile': 'प्रोफाइल',
    'availability': 'रगत उपलब्धता',
    'requests': 'रगत अनुरोध',
    'camps': 'रक्तदान शिविर',
    'ai_assistant': 'ई-ब्लड एआई',
    'sos': 'आकस्मिक रगत',
    'donor_id': 'दाता परिचयपत्र',
    'certificates': 'प्रमाणपत्रहरू',
    'rewards': 'पुरस्कारहरू',
    'notifications': 'सूचनाहरू',
    'deliveries': 'डेलिभरी',
    'map_explorer': 'खोज्नुहोस्',
    'support': 'सहायता केन्द्र',
    'settings': 'सेटिङ र पहुँच',
    'admin_verify_title': 'प्रशासक प्रमाणीकरण',
    'admin_otp_label': '६-अंकको लगइन कोड',
    'admin_verify_btn': 'प्रमाणित गरेर खोल्नुहोस्',
    'admin_resend': 'कोड पुनः पठाउनुहोस्',
    'admin_resend_wait': 'पुनः पठाउन',
    'admin_back_login': 'लगइनमा फर्कनुहोस्',
    'admin_otp_sent': '६-अंकको सुरक्षा कोड पठाइएको छ:',
    'admin_expires': 'समाप्ति',
    'admin_attempts_left': 'बाँकी प्रयास',
    'admin_otp_expired': 'यो कोड समाप्त भएको छ। नयाँ कोड पुनः पठाउनुहोस्।',
    'admin_otp_too_many': 'धेरै गलत प्रयास। नयाँ कोड पुनः पठाउनुहोस्।',
    'admin_otp_incomplete': 'पूरा ६-अंकको कोड प्रविष्ट गर्नुहोस्।',
    'cred_verify_title': 'तपाईंको पहिचान प्रमाणित गर्नुहोस्',
    'cred_verify_btn': 'कोड प्रमाणित गर्नुहोस्',
    'cred_resend': 'OTP पुनः पठाउनुहोस्',
    'cred_code_expiry': 'कोड समाप्ति',
    'cred_proceed_login': 'लगइनमा अघि बढ्नुहोस्',
    'cred_updated': 'प्रमाणपत्र अद्यावधिक भयो!',
    'cred_otp_label': '६-अंकको प्रमाणीकरण कोड',
  };
}

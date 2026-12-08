import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'eblood_api.dart';

class PreferencesState extends ChangeNotifier {
  static const String _themeKey = 'eblood_pref_theme';
  static const String _contrastKey = 'eblood_pref_high_contrast';
  static const String _largeTextKey = 'eblood_pref_large_text';
  static const String _fontScaleKey = 'eblood_pref_font_scale';
  static const String _reduceMotionKey = 'eblood_pref_reduce_motion';
  static const String _hintsKey = 'eblood_pref_screen_reader_hints';

  String _theme = 'light'; // light | dark | system
  bool _highContrast = false;
  bool _largeText = false;
  double _fontScale = 1.0;
  bool _reduceMotion = false;
  bool _screenReaderHints = false;
  bool _loaded = false;

  String get theme => _theme;
  bool get highContrast => _highContrast;
  bool get largeText => _largeText;
  double get fontScale => _largeText && _fontScale < 1.18 ? 1.2 : _fontScale;
  bool get reduceMotion => _reduceMotion;
  bool get screenReaderHints => _screenReaderHints;
  bool get isLoaded => _loaded;

  ThemeMode get themeMode {
    switch (_theme) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  Future<void> loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    _theme = prefs.getString(_themeKey) ?? 'light';
    _highContrast = prefs.getBool(_contrastKey) ?? false;
    _largeText = prefs.getBool(_largeTextKey) ?? false;
    _fontScale = prefs.getDouble(_fontScaleKey) ?? 1.0;
    _reduceMotion = prefs.getBool(_reduceMotionKey) ?? false;
    _screenReaderHints = prefs.getBool(_hintsKey) ?? false;
    _loaded = true;
    notifyListeners();
  }

  Future<void> syncFromServer(EBloodApi api) async {
    try {
      final data = await api.getPreferences();
      if (data.isEmpty) return;
      _theme = (data['theme'] ?? _theme).toString().toLowerCase();
      if (data['highContrast'] is bool) {
        _highContrast = data['highContrast'] as bool;
      }
      if (data['largeText'] is bool) {
        _largeText = data['largeText'] as bool;
      }
      final fs = double.tryParse('${data['fontScale'] ?? ''}');
      if (fs != null && fs >= 0.85 && fs <= 1.5) {
        _fontScale = fs;
      }
      if (data['reduceMotion'] is bool) {
        _reduceMotion = data['reduceMotion'] as bool;
      }
      if (data['screenReaderHints'] is bool) {
        _screenReaderHints = data['screenReaderHints'] as bool;
      }
      await _persistLocal();
      notifyListeners();
    } catch (_) {
      // Keep local preferences when offline or endpoint not yet deployed
    }
  }

  Future<void> update({
    EBloodApi? api,
    String? theme,
    bool? highContrast,
    bool? largeText,
    double? fontScale,
    bool? reduceMotion,
    bool? screenReaderHints,
  }) async {
    if (theme != null) _theme = theme;
    if (highContrast != null) _highContrast = highContrast;
    if (largeText != null) _largeText = largeText;
    if (fontScale != null) _fontScale = fontScale.clamp(0.85, 1.45);
    if (reduceMotion != null) _reduceMotion = reduceMotion;
    if (screenReaderHints != null) _screenReaderHints = screenReaderHints;
    notifyListeners();
    await _persistLocal();
    if (api != null) {
      try {
        await api.updatePreferences({
          'theme': _theme,
          'highContrast': _highContrast,
          'largeText': _largeText,
          'fontScale': _fontScale,
          'reduceMotion': _reduceMotion,
          'screenReaderHints': _screenReaderHints,
        });
      } catch (_) {}
    }
  }

  Future<void> _persistLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, _theme);
    await prefs.setBool(_contrastKey, _highContrast);
    await prefs.setBool(_largeTextKey, _largeText);
    await prefs.setDouble(_fontScaleKey, _fontScale);
    await prefs.setBool(_reduceMotionKey, _reduceMotion);
    await prefs.setBool(_hintsKey, _screenReaderHints);
  }
}

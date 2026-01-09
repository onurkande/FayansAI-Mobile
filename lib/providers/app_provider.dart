import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

/// Uygulama genel ayarları için state management
/// İlk açılış, tema, dil gibi ayarları yönetir
class AppProvider with ChangeNotifier {
  final SharedPreferences _prefs;

  bool _isFirstLaunch = true;
  bool _isDarkMode = false;

  AppProvider(this._prefs) {
    _loadSettings();
  }

  bool get isFirstLaunch => _isFirstLaunch;
  bool get isDarkMode => _isDarkMode;

  /// Ayarları yükle
  Future<void> _loadSettings() async {
    _isFirstLaunch = _prefs.getBool(AppConstants.keyIsFirstLaunch) ?? true;
    _isDarkMode = _prefs.getBool('is_dark_mode') ?? false;
    notifyListeners();
  }

  /// İlk açılış tamamlandı olarak işaretle
  Future<void> setFirstLaunchCompleted() async {
    _isFirstLaunch = false;
    await _prefs.setBool(AppConstants.keyIsFirstLaunch, false);
    notifyListeners();
  }

  /// Tema değiştir
  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    await _prefs.setBool('is_dark_mode', _isDarkMode);
    notifyListeners();
  }
}


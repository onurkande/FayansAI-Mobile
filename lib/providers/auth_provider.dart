import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

/// Authentication state management
/// Kullanıcı giriş/çıkış durumunu yönetir
class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final SharedPreferences _prefs;

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider(this._prefs) {
    _loadUserFromStorage();
  }

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  /// SharedPreferences'tan kullanıcı bilgisini yükle
  Future<void> _loadUserFromStorage() async {
    try {
      final isLoggedIn = _prefs.getBool(AppConstants.keyIsLoggedIn) ?? false;
      if (isLoggedIn) {
        final userId = _prefs.getString(AppConstants.keyUserId);
        final userEmail = _prefs.getString(AppConstants.keyUserEmail);
        final userName = _prefs.getString(AppConstants.keyUserName);
        if (userId != null && userEmail != null && userName != null) {
          _user = User(
            id: userId,
            email: userEmail,
            name: userName,
          );
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error loading user from storage: $e');
    }
  }

  /// Kullanıcı bilgisini SharedPreferences'a kaydet
  Future<void> _saveUserToStorage(User? user) async {
    if (user == null) return;
    await _prefs.setBool(AppConstants.keyIsLoggedIn, true);
    await _prefs.setString(AppConstants.keyUserId, user.id);
    await _prefs.setString(AppConstants.keyUserEmail, user.email);
    await _prefs.setString(AppConstants.keyUserName, user.name);
  }

  /// Login işlemi
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.login(email, password);
      _user = user;
      await _saveUserToStorage(user);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Register işlemi
  Future<bool> register(String email, String password, String name) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.register(email, password, name);
      _user = user;
      await _saveUserToStorage(user);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Logout işlemi
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.logout();
      _user = null;
      await _prefs.remove(AppConstants.keyIsLoggedIn);
      await _prefs.remove(AppConstants.keyUserId);
      await _prefs.remove(AppConstants.keyUserEmail);
      await _prefs.remove(AppConstants.keyUserName);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Hata mesajını temizle
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}


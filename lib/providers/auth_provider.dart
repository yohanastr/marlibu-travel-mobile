import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'auth_user';

  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _isLoggedIn = false;
  String? _token;
  Map<String, dynamic>? _user;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  String? get errorMessage => _errorMessage;

  /// Panggil saat aplikasi dibuka (misalnya di splash screen)
  /// untuk memulihkan sesi login yang tersimpan.
  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);

    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      try {
        _user = Map<String, dynamic>.from(jsonDecode(userJson) as Map);
      } catch (_) {
        _user = null;
      }
    }

    _isLoggedIn = _token != null && _token!.isNotEmpty;
    notifyListeners();
  }

  Future<bool> login(String identifier, String password) {
    return _handleAuth(() => _authService.login(identifier, password));
  }

  /// Dipakai di Android (tombol Google buatan sendiri).
  Future<bool> loginWithGoogle() {
    return _handleAuth(() => _authService.loginWithGoogle());
  }

  /// Dipakai di web: idToken datang dari tombol resmi Google.
  Future<bool> loginWithGoogleToken(String idToken) {
    return _handleAuth(() => _authService.loginWithGoogleIdToken(idToken));
  }

  /// Register tidak otomatis login; return true kalau pendaftaran berhasil.
  Future<bool> register({
    required String name,
    required String username,
    required String email,
    required String password,
    String? phone,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _authService.register(
      name: name,
      username: username,
      email: email,
      password: password,
      phone: phone,
    );

    final success = result['success'] == true;
    if (!success) {
      _errorMessage = result['message']?.toString() ?? 'Pendaftaran gagal';
    }
    _setLoading(false);
    return success;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);

    // Bersihkan juga status Google Sign-In milik plugin.
    await _authService.signOutGoogle();

    _token = null;
    _user = null;
    _isLoggedIn = false;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ---------- helper privat ----------

  Future<bool> _handleAuth(
      Future<Map<String, dynamic>> Function() action) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await action();

    if (result['success'] == true) {
      final saved = await _saveSession(result['data']);
      if (!saved) {
        _errorMessage = 'Respons server tidak berisi token.';
      }
      _setLoading(false);
      return saved;
    }

    _errorMessage = result['message']?.toString() ?? 'Terjadi kesalahan';
    _setLoading(false);
    return false;
  }

  Future<bool> _saveSession(dynamic data) async {
    final map =
        data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    final inner = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;

    final token =
        (inner['token'] ?? inner['accessToken'] ?? inner['access_token'])
            ?.toString();
    if (token == null || token.isEmpty) return false;

    final user = inner['user'] is Map
        ? Map<String, dynamic>.from(inner['user'] as Map)
        : null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    if (user != null) {
      await prefs.setString(_userKey, jsonEncode(user));
    }

    _token = token;
    _user = user;
    _isLoggedIn = true;
    return true;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
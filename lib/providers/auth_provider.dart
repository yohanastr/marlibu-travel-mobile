import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../utils/token_helper.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Dipakai splash screen: true jika ada token tersimpan.
  Future<bool> hasToken() async {
    final token = await TokenHelper.getToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> login(String identifier, String password) {
    return _authenticate(_authService.login(identifier, password));
  }

  Future<bool> register({
    required String name,
    required String username,
    required String email,
    required String password,
    String? phone,
  }) {
    return _authenticate(_authService.register(
      name: name,
      username: username,
      email: email,
      password: password,
      phone: phone,
    ));
  }

  // Alur sama untuk login & register: simpan token + user.
  Future<bool> _authenticate(Future<Map<String, dynamic>> request) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await request;

    if (result['success'] == true) {
      final data = result['data'];
      await TokenHelper.saveToken(data['token'] as String);
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoading = false;
      notifyListeners();
      return true;
    }

    _errorMessage = result['message']?.toString() ?? 'Terjadi kesalahan';
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await TokenHelper.clearToken();
    _user = null;
    notifyListeners();
  }
}
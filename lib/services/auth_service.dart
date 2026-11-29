import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class AuthService {
  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'message': (data is Map ? data['message'] : null) ?? 'Permintaan gagal',
      };
    } on TimeoutException {
      return {'success': false, 'message': 'Server tidak merespons. Coba lagi.'};
    } catch (e) {
      // Tampilkan error asli agar mudah dilacak saat development
      debugPrint('AuthService error [$url]: $e');
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server ($e)',
      };
    }
  }

  // identifier = email ATAU username
  Future<Map<String, dynamic>> login(String identifier, String password) {
    return _post('/auth/mobile/login', {
      'identifier': identifier,
      'password': password,
    });
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String username,
    required String email,
    required String password,
    String? phone,
  }) {
    return _post('/auth/register', {
      'name': name,
      'username': username,
      'email': email,
      'password': password,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }
}
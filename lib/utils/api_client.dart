import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/api_config.dart';
import 'token_helper.dart';

/// HTTP client dengan header Authorization otomatis.
/// Return: {'success': bool, 'data': <json>, 'message': String?, 'statusCode': int?}
class ApiClient {
  static Future<Map<String, String>> _headers() async {
    final token = await TokenHelper.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> _handle(Future<http.Response> req) async {
    try {
      final response = await req.timeout(const Duration(seconds: 15));
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      final ok = response.statusCode >= 200 && response.statusCode < 300;

      return {
        'success': ok,
        'statusCode': response.statusCode,
        'data': decoded,
        if (!ok)
          'message': (decoded is Map ? decoded['message'] : null) ?? 'Permintaan gagal',
      };
    } catch (_) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server'};
    }
  }

  static Future<Map<String, dynamic>> get(String path) async =>
      _handle(http.get(Uri.parse('${ApiConfig.baseUrl}$path'), headers: await _headers()));

  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async =>
      _handle(http.post(Uri.parse('${ApiConfig.baseUrl}$path'), headers: await _headers(), body: jsonEncode(body)));

  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) async =>
      _handle(http.put(Uri.parse('${ApiConfig.baseUrl}$path'), headers: await _headers(), body: jsonEncode(body)));
}
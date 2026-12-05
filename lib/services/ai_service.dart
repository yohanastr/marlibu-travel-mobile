import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/token_helper.dart';
import 'api_config.dart';

class AiService {
  /// [history] berisi pesan sebelumnya: {'role': 'user' | 'model', 'text': '...'}
  ///
  /// Hasil: {'success': true, 'reply': String}
  ///    atau {'success': false, 'message': String}
  Future<Map<String, dynamic>> sendMessage({
    required String message,
    required List<Map<String, String>> history,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/mobile/ai/chat');

    try {
      final token = await TokenHelper.getToken();

      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'message': message,
              'history': history,
            }),
          )
          // AI butuh waktu lebih lama daripada API biasa
          .timeout(const Duration(seconds: 40));

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data is Map) {
        final reply = data['data']?['reply']?.toString().trim();
        if (reply != null && reply.isNotEmpty) {
          return {'success': true, 'reply': reply};
        }
      }

      if (response.statusCode == 401) {
        return {
          'success': false,
          'message': 'Sesi Anda berakhir. Silakan login ulang.',
        };
      }

      return {
        'success': false,
        'message': (data is Map ? data['message'] : null) ??
            'Asisten AI sedang tidak dapat menjawab. Coba lagi nanti.',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Asisten membutuhkan waktu terlalu lama. Coba lagi.',
      };
    } catch (e) {
      debugPrint('AiService error [$url]: $e');
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server.',
      };
    }
  }
}
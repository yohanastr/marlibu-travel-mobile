import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/token_helper.dart';
import 'api_config.dart';

class RefundService {
  Future<Map<String, dynamic>> submitRefund({
    required String kodeBooking,
    required String nomorTelepon,
    required String alasan,
    required String penjelasan,
    required String metode,
    required String nomorRekening,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/refunds/mobile');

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
              'kode_booking': kodeBooking,
              'nomor_telepon': nomorTelepon,
              'alasan': alasan,
              'penjelasan': penjelasan,
              'metode': metode,
              'nomor_rekening': nomorRekening,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data};
      }

      return {
        'success': false,
        'message':
            (data is Map ? data['message'] : null) ?? 'Gagal mengajukan refund',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Server tidak merespons. Coba lagi.',
      };
    } catch (e) {
      debugPrint('RefundService error [$url]: $e');
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server ($e)',
      };
    }
  }
}
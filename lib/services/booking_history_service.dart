
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

class BookingHistoryService {
  static const String _tokenKey = 'auth_token';

  /// Mengambil riwayat booking reguler dan private trip
  /// berdasarkan akun yang sedang login.
  Future<List<Map<String, dynamic>>> getMyBookings() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final url = Uri.parse('${ApiConfig.baseUrl}/mobile/bookings');
    debugPrint('BASE URL: ${ApiConfig.baseUrl}');
debugPrint('REQUEST URL: $url');

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 20));
      debugPrint('URL API: $url');
debugPrint('STATUS CODE: ${response.statusCode}');
debugPrint('RESPONSE BODY: ${response.body}');

      debugPrint('STATUS CODE: ${response.statusCode}');
debugPrint('RESPONSE BODY: ${response.body}');

      final dynamic decoded = jsonDecode(response.body);

      if (response.statusCode == 401) {
        throw Exception('Sesi login berakhir. Silakan login kembali.');
      }

      if (response.statusCode != 200) {
        final message = decoded is Map
            ? decoded['message']?.toString()
            : null;

        throw Exception(
          message ?? 'Gagal mengambil riwayat booking.',
        );
      }

      if (decoded is! Map || decoded['success'] != true) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ??
                  'Respons server tidak valid.'
              : 'Format respons server tidak valid.',
        );
      }

      final dynamic data = decoded['data'];

      if (data == null) {
        return [];
      }

      if (data is! List) {
        throw Exception('Format data riwayat booking tidak valid.');
      }

      return data.map<Map<String, dynamic>>((item) {
        if (item is Map) {
          return Map<String, dynamic>.from(item);
        }

        throw Exception('Data booking memiliki format tidak valid.');
      }).toList();
    } catch (e) {
      debugPrint('BookingHistoryService error: $e');

      if (e is Exception) {
        rethrow;
      }

      throw Exception('Tidak dapat terhubung ke server: $e');
    }
  }
}

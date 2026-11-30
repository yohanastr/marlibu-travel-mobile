import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/transport_model.dart';
import '../utils/token_helper.dart';
import 'api_config.dart';

class TransportService {
  // Mengambil semua daftar unit transportasi
  Future<List<TransportModel>> getTransports({bool onlyAvailable = true}) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/transports');

    try {
      // Ambil token jika user sudah login (tetap jalan meski token null jika endpoint publik)
      final token = await TokenHelper.getToken();

      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      final response = await http.get(url, headers: headers);

      // Cek di Debug Console VS Code untuk memastikan JSON dari backend masuk
      debugPrint('GET /transports [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);

        // Tangani format { success: true, data: [...] } maupun langsung List [...]
        final List<dynamic> rawList = decoded is List
            ? decoded
            : (decoded['data'] as List<dynamic>? ?? []);

        final transports =
            rawList.map((item) => TransportModel.fromJson(item)).toList();

        // Filter hanya unit yang berstatus 'available' untuk Private Trip
        if (onlyAvailable) {
          return transports
              .where((t) => t.status.toLowerCase() == 'available')
              .toList();
        }

        return transports;
      } else {
        throw Exception(
          'Gagal memuat data transportasi (Status: ${response.statusCode})',
        );
      }
    } catch (e) {
      debugPrint('Error TransportService: $e');
      rethrow;
    }
  }
}
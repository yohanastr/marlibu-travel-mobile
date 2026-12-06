import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/promo_model.dart';
import 'api_config.dart';

class PromoService {
  /// Mengambil promo yang sedang aktif dari backend.
  Future<List<PromoModel>> getActivePromos() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/promos/active');

    final res = await http
        .get(uri, headers: {'Content-Type': 'application/json'})
        .timeout(const Duration(seconds: 10));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final decoded = jsonDecode(res.body);
      final dynamic rawCandidate = decoded is List
          ? decoded
          : (decoded is Map ? (decoded['data'] ?? const []) : const []);
      final List<dynamic> rawList =
          rawCandidate is List ? rawCandidate : const [];

      return rawList
          .whereType<Map>()
          .map((e) => PromoModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    throw Exception('Gagal mengambil promo (${res.statusCode})');
  }
}
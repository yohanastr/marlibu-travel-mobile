import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/schedule_model.dart';
import 'api_config.dart';

class ScheduleService {
  Future<List<ScheduleModel>> searchSchedules({
    String? origin,
    String? destination,
    String? date,
  }) async {
    final query = <String, String>{};
    if (origin != null && origin.trim().isNotEmpty) {
      query['origin'] = origin.trim();
    }
    if (destination != null && destination.trim().isNotEmpty) {
      query['destination'] = destination.trim();
    }
    if (date != null && date.trim().isNotEmpty) {
      query['date'] = date.trim();
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/schedules')
        .replace(queryParameters: query.isEmpty ? null : query);

    final res = await http
        .get(uri, headers: {'Content-Type': 'application/json'})
        .timeout(const Duration(seconds: 15));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final decoded = jsonDecode(res.body);
      final List rawList = decoded is List
          ? decoded
          : (decoded['data'] ?? decoded['schedules'] ?? []);
      return rawList
          .map((e) => ScheduleModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw Exception('Gagal mengambil jadwal (${res.statusCode})');
  }
}
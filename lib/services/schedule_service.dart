import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/schedule_model.dart';
import 'api_config.dart';

typedef RouteDurationMap = Map<int, int>;

class ScheduleService {
  String? _normalizeDateQuery(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return null;

    final isoMatch = RegExp(r'(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
    if (isoMatch != null) {
      return '${isoMatch.group(1)}-${isoMatch.group(2)}-${isoMatch.group(3)}';
    }

    final dmyMatch =
        RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(text);
    if (dmyMatch != null) {
      final d = dmyMatch.group(1)!.padLeft(2, '0');
      final m = dmyMatch.group(2)!.padLeft(2, '0');
      final y = dmyMatch.group(3)!;
      return '$y-$m-$d';
    }

    return text;
  }

  Future<RouteDurationMap> _fetchRouteDurations() async {
    final RouteDurationMap result = {};
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/routes');
      final res = await http
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        final dynamic rawCandidate = decoded is List
            ? decoded
            : (decoded is Map
                ? (decoded['data'] ?? decoded['routes'] ?? const [])
                : const []);
        final List<dynamic> rawList =
            rawCandidate is List ? rawCandidate : const [];
        for (final item in rawList) {
          if (item is Map) {
            final rMap = Map<String, dynamic>.from(item);
            final id = int.tryParse((rMap['id'] ?? '0').toString()) ?? 0;
            final rawDur = rMap['estimated_duration'] ??
                rMap['duration_minutes'] ??
                rMap['estimasi_menit'] ??
                rMap['duration'] ??
                rMap['durasi'];
            final mins = rawDur is int
                ? rawDur
                : (rawDur is num
                    ? rawDur.round()
                    : int.tryParse((rawDur ?? '')
                        .toString()
                        .replaceAll(RegExp(r'[^0-9]'), '')));
            if (id > 0 && mins != null && mins > 0) {
              result[id] = mins;
            }
          }
        }
      }
    } catch (_) {}
    return result;
  }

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
    final normalizedDate = _normalizeDateQuery(date);
    if (normalizedDate != null && normalizedDate.isNotEmpty) {
      query['date'] = normalizedDate;
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/schedules')
        .replace(queryParameters: query.isEmpty ? null : query);

    final res = await http
        .get(uri, headers: {'Content-Type': 'application/json'})
        .timeout(const Duration(seconds: 15));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final decoded = jsonDecode(res.body);
      final dynamic rawCandidate = decoded is List
          ? decoded
          : (decoded is Map
              ? (decoded['data'] ?? decoded['schedules'] ?? const [])
              : const []);
      final List<dynamic> rawList =
          rawCandidate is List ? rawCandidate : const [];
      final RouteDurationMap routeDurations = await _fetchRouteDurations();

      return rawList
          .whereType()
          .map(
            (e) => ScheduleModel.fromJson(
              Map<String, dynamic>.from(e),
              routeDurationsById: routeDurations,
            ),
          )
          .toList();
    }
    throw Exception('Gagal mengambil jadwal (${res.statusCode})');
  }
}
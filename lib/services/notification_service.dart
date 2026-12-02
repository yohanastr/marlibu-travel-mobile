import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/token_helper.dart';
import 'api_config.dart';

class NotificationService {
  Future<Map<String, String>> _headers() async {
    final token = await TokenHelper.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Hasil: {'success': true, 'items': List<Map<String, dynamic>>, 'unread_count': int}
  /// atau   {'success': false, 'message': String}
  Future<Map<String, dynamic>> getNotifications() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/notifications');

    try {
      final response = await http
          .get(url, headers: await _headers())
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          body is Map) {
        final raw = body['data'];
        final items = <Map<String, dynamic>>[];
        if (raw is List) {
          for (final e in raw) {
            if (e is Map) items.add(Map<String, dynamic>.from(e));
          }
        }
        return {
          'success': true,
          'items': items,
          'unread_count': int.tryParse('${body['unread_count']}') ?? 0,
        };
      }

      return {
        'success': false,
        'message': (body is Map ? body['message'] : null) ??
            'Gagal memuat notifikasi',
      };
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Server tidak merespons. Coba lagi.',
      };
    } catch (e) {
      debugPrint('NotificationService error [$url]: $e');
      return {
        'success': false,
        'message': 'Tidak dapat terhubung ke server',
      };
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/notifications/$id/read'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('markAsRead error: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/notifications/read-all'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('markAllAsRead error: $e');
    }
  }
}
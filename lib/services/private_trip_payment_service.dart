
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import '../utils/token_helper.dart';

class PrivateTripPaymentService {
  String _paymentMethod(String selectedMethod) {
    switch (selectedMethod.trim().toLowerCase()) {
      case 'qris':
        return 'qris';
      case 'dana':
        return 'e_wallet';
      case 'transfer bank':
        return 'bank_transfer';
      default:
        throw Exception('Metode pembayaran tidak dikenali.');
    }
  }

  Future<Map<String, dynamic>> uploadProof({
    required String bookingCode,
    required String selectedMethod,
    required PlatformFile file,
    String? transactionReference,
  }) async {
    final token = await TokenHelper.getToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Sesi login tidak ditemukan. Silakan login kembali.',
      );
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/mobile/private-trips/bookings/'
      '${Uri.encodeComponent(bookingCode)}/payment-proof',
    );

    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['payment_method'] = _paymentMethod(selectedMethod);

    if (transactionReference != null &&
        transactionReference.trim().isNotEmpty) {
      request.fields['transaction_reference'] =
          transactionReference.trim();
    }

    // Mengirim file bukti pembayaran
    if (file.path == null || file.path!.isEmpty) {
      throw Exception(
        'File tidak dapat dibaca. Silakan pilih ulang bukti pembayaran.',
      );
    }

    request.files.add(
      await http.MultipartFile.fromPath(
        'proof',
        file.path!,
        filename: file.name,
      ),
    );

    final streamed = await request
        .send()
        .timeout(const Duration(seconds: 30));

    final response = await http.Response.fromStream(streamed);

    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw Exception(
        decoded['message'] ?? 'Gagal mengirim bukti pembayaran.',
      );
    }

    final data = decoded['data'];

    return data is Map<String, dynamic>
        ? data
        : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getStatus(
    String bookingCode,
  ) async {
    final token = await TokenHelper.getToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Sesi login tidak ditemukan. Silakan login kembali.',
      );
    }

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/mobile/private-trips/bookings/'
      '${Uri.encodeComponent(bookingCode)}/payment-status',
    );

    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 15));

    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw Exception(
        decoded['message'] ?? 'Gagal mengambil status pembayaran.',
      );
    }

    final data = decoded['data'];

    return data is Map<String, dynamic>
        ? data
        : <String, dynamic>{};
  }
}

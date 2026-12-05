import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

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

  // Menentukan Content-Type file secara eksplisit
  // agar diterima oleh filter multer di backend.
  MediaType _mediaType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();

    switch (ext) {
      case 'png':
        return MediaType('image', 'png');
      case 'pdf':
        return MediaType('application', 'pdf');
      case 'jpg':
      case 'jpeg':
      default:
        return MediaType('image', 'jpeg');
    }
  }

  // Membaca respons dengan aman (tidak crash jika bukan JSON).
  Map<String, dynamic> _decodeBody(http.Response response) {
    if (response.body.isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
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
      ..headers['Accept'] = 'application/json'
      ..fields['payment_method'] = _paymentMethod(selectedMethod);

    if (transactionReference != null &&
        transactionReference.trim().isNotEmpty) {
      request.fields['transaction_reference'] =
          transactionReference.trim();
    }

    // Kirim file sebagai bytes (aman untuk Android, iOS, dan Web).
    final bytes = await file.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception(
        'File tidak dapat dibaca. Silakan pilih ulang bukti pembayaran.',
      );
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'proof',
        bytes,
        filename: file.name,
        contentType: _mediaType(file.name),
      ),
    );

    http.StreamedResponse streamed;

    try {
      streamed = await request
          .send()
          .timeout(const Duration(seconds: 30));
    } on http.ClientException catch (e) {
      throw Exception(
        'Tidak dapat terhubung ke server. '
        'Pastikan backend berjalan. (${e.message})',
      );
    }

    final response = await http.Response.fromStream(streamed);
    final decoded = _decodeBody(response);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw Exception(
        decoded['message'] ??
            'Gagal mengirim bukti pembayaran (${response.statusCode}).',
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

    final decoded = _decodeBody(response);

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
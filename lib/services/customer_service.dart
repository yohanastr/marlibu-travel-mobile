import '../models/customer_model.dart';
import '../models/profile_summary_model.dart';
import '../utils/api_client.dart';

class CustomerService {
  // Ambil profil user yang sedang login
  Future<Map<String, dynamic>> getProfile() async {
    final res = await ApiClient.get('/mobile/profile');
    return _parse(res);
  }

  // Simpan perubahan profil (email tidak bisa diubah)
  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
    String? address,
  }) async {
    final res = await ApiClient.put('/mobile/profile', {
      'name': name,
      'phone': phone ?? '',
      if (address != null) 'address': address,
    });
    return _parse(res);
  }

  // Ambil statistik perjalanan + riwayat booking milik user
  Future<Map<String, dynamic>> getSummary() async {
    final res = await ApiClient.get('/mobile/profile/summary');

    if (res['success'] == true) {
      final body = res['data'];
      final summary = ProfileSummary.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
      return {'success': true, 'summary': summary};
    }

    return {
      'success': false,
      'statusCode': res['statusCode'],
      'message': res['message'] ?? 'Terjadi kesalahan',
    };
  }

  Map<String, dynamic> _parse(Map<String, dynamic> res) {
    if (res['success'] == true) {
      final body = res['data'];
      final profile = CustomerModel.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
      return {'success': true, 'profile': profile};
    }

    return {
      'success': false,
      'statusCode': res['statusCode'],
      'message': res['message'] ?? 'Terjadi kesalahan',
    };
  }
}
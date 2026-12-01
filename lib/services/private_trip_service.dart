import '../models/private_trip_model.dart';
import '../utils/api_client.dart';
import '../utils/format_helper.dart';

class PrivateTripException implements Exception {
  final String message;
  PrivateTripException(this.message);

  @override
  String toString() => message;
}

class PrivateTripService {
  static const String _base = '/mobile/private-trips';

  void _ensureSuccess(Map<String, dynamic> res, String fallback) {
    if (res['success'] != true) {
      throw PrivateTripException((res['message'] ?? fallback).toString());
    }
  }

  // Backend membalas { success, data: ... }, ApiClient membungkusnya lagi di 'data'
  dynamic _payload(Map<String, dynamic> res) {
    final body = res['data'];
    return body is Map ? body['data'] : null;
  }

  // GET /mobile/private-trips/cities
  Future<List<PrivateTripCity>> getCities() async {
    final res = await ApiClient.get('$_base/cities');
    _ensureSuccess(res, 'Gagal memuat daftar kota');

    final payload = _payload(res);
    if (payload is! List) return [];

    return payload
        .whereType<Map<String, dynamic>>()
        .map(PrivateTripCity.fromJson)
        .toList();
  }

  // GET /mobile/private-trips/units?passengers=N
  Future<List<PrivateTripUnit>> getUnits(int passengers) async {
    final res = await ApiClient.get('$_base/units?passengers=$passengers');
    _ensureSuccess(res, 'Gagal memuat daftar kendaraan');

    final payload = _payload(res);
    if (payload is! List) return [];

    return payload
        .whereType<Map<String, dynamic>>()
        .map(PrivateTripUnit.fromJson)
        .toList();
  }

  // POST /mobile/private-trips/bookings
  Future<PrivateTripBooking> createBooking({
    required PrivateTripCity city,
    required PrivateTripUnit unit,
    required PrivateTripOrder order,
  }) async {
    final res = await ApiClient.post('$_base/bookings', {
      'city_id': city.id,
      'transport_id': unit.id,
      'passenger_count': order.jumlahPenumpang,
      'contact_name': order.namaPemesan,
      'contact_phone': order.noHp,
      'pickup_address': order.titikJemput,
      'pickup_maps_link': order.linkMaps,
      'pickup_date': FormatHelper.tanggalApi(order.tanggalJemput),
      'pickup_time': order.jamJemput,
      'notes': '',
    });

    _ensureSuccess(res, 'Gagal membuat booking');

    final payload = _payload(res);
    if (payload is! Map<String, dynamic>) {
      throw PrivateTripException('Respons server tidak valid');
    }

    return PrivateTripBooking.fromJson(payload);
  }
}
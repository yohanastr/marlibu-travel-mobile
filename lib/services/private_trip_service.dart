import '../models/private_trip_model.dart';
import '../utils/api_client.dart';
import '../utils/format_helper.dart';

class PrivateTripException implements Exception {
  final String message;
  PrivateTripException(this.message);

  @override
  String toString() => message;
}

// BARU: hasil pengecekan kode promo dari server
class PrivateTripPromoResult {
  final String code;
  final int discountAmount;

  PrivateTripPromoResult({
    required this.code,
    required this.discountAmount,
  });
}

class PrivateTripService {
  static const String _base = '/mobile/private-trips';

  void _ensureSuccess(Map<String, dynamic> res, String fallback) {
    if (res['success'] != true) {
      throw PrivateTripException((res['message'] ?? fallback).toString());
    }
  }

  // Backend membalas { success, data: ... },
  // ApiClient membungkusnya lagi di 'data'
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

  // GET /mobile/private-trips/limits
  // Batas maksimal penumpang = kapasitas unit terbesar
  Future<int> getMaxPassengers() async {
    final res = await ApiClient.get('$_base/limits');
    _ensureSuccess(res, 'Gagal memuat batas penumpang');

    final payload = _payload(res);
    if (payload is! Map) return 0;

    final raw = payload['max_passengers']?.toString() ?? '';
    return (num.tryParse(raw) ?? 0).round();
  }

  // GET /mobile/private-trips/units?passengers=N
  Future<List<PrivateTripUnit>> getUnits(int passengers) async {
    final res = await ApiClient.get(
      '$_base/units?passengers=$passengers',
    );
    _ensureSuccess(res, 'Gagal memuat daftar kendaraan');

    final payload = _payload(res);
    if (payload is! List) return [];

    return payload
        .whereType<Map<String, dynamic>>()
        .map(PrivateTripUnit.fromJson)
        .toList();
  }

  // BARU: POST /promos/validate
  // Server menghitung diskon; aplikasi hanya menampilkan hasilnya.
  Future<PrivateTripPromoResult> validatePromo({
    required String code,
    required int subtotal,
  }) async {
    final res = await ApiClient.post('/promos/validate', {
      'promo_code': code,
      'subtotal': subtotal,
    });
    _ensureSuccess(res, 'Kode promo tidak dapat dipakai');

    final body = res['data'];
    final data = body is Map ? body['data'] : null;
    if (data is! Map) {
      throw PrivateTripException('Respons promo tidak valid');
    }

    final discount =
        num.tryParse((data['discount_amount'] ?? 0).toString())
                ?.round() ??
            0;

    return PrivateTripPromoResult(
      code: (data['promo_code'] ?? data['code'] ?? code).toString(),
      discountAmount: discount < 0 ? 0 : discount,
    );
  }

  // POST /mobile/private-trips/bookings
  Future<PrivateTripBooking> createBooking({
    required PrivateTripCity city,
    required PrivateTripUnit unit,
    required PrivateTripOrder order,
    String? promoCode, // BARU: kode promo opsional
  }) async {
    final res = await ApiClient.post('$_base/bookings', {
      'city_id': city.id,
      'transport_id': unit.id,
      'passenger_count': order.jumlahPenumpang,
      'contact_name': order.namaPemesan,
      'contact_phone': order.noHp,
      'pickup_address': order.titikJemput,
      'pickup_maps_link': order.linkMaps,
      // BARU: AREA
      'pickup_area': order.pickupArea,
      'pickup_date': FormatHelper.tanggalApi(order.tanggalJemput),
      'pickup_time': order.jamJemput,
      'notes': '',
      if (promoCode != null && promoCode.trim().isNotEmpty)
        'promo_code': promoCode.trim(),
    });

    _ensureSuccess(res, 'Gagal membuat booking');

    final payload = _payload(res);
    if (payload is! Map<String, dynamic>) {
      throw PrivateTripException('Respons server tidak valid');
    }

    return PrivateTripBooking.fromJson(payload);
  }
}
int _toInt(dynamic value) {
  return (num.tryParse(value?.toString() ?? '') ?? 0).round();
}

String? _nullableString(dynamic value) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty) return null;
  return text;
}

class PrivateTripDestination {
  final int id;
  final String name;
  final String? description;

  PrivateTripDestination({
    required this.id,
    required this.name,
    this.description,
  });

  factory PrivateTripDestination.fromJson(Map<String, dynamic> json) {
    return PrivateTripDestination(
      id: _toInt(json['id']),
      name: (json['destination_name'] ?? '').toString(),
      description: _nullableString(json['description']),
    );
  }
}

class PrivateTripCity {
  final int id;
  final String cityName;
  final String? description;
  final String? imageUrl;
  final int price;
  final int durationDays;
  final List<String> facilities;
  final List<PrivateTripDestination> destinations;

  PrivateTripCity({
    required this.id,
    required this.cityName,
    this.description,
    this.imageUrl,
    required this.price,
    required this.durationDays,
    required this.facilities,
    required this.destinations,
  });

  // Kode singkat kota untuk tampilan ringkasan (YOG, BAL, BRO)
  String get shortCode {
    final upper = cityName.toUpperCase();
    return upper.length >= 3 ? upper.substring(0, 3) : upper;
  }

  // Lebih dari sehari = butuh menginap
  bool get isMultiDay => durationDays > 1;

  int get nights => isMultiDay ? durationDays - 1 : 0;

  // "2 Hari 1 Malam" atau "1 Hari"
  String get durasiLabel =>
      isMultiDay ? '$durationDays Hari $nights Malam' : '1 Hari';

  factory PrivateTripCity.fromJson(Map<String, dynamic> json) {
    final rawFacilities = (json['facilities'] ?? '').toString();
    final rawDestinations = json['destinations'];
    final days = _toInt(json['duration_days']);

    return PrivateTripCity(
      id: _toInt(json['id']),
      cityName: (json['city_name'] ?? '').toString(),
      description: _nullableString(json['description']),
      imageUrl: _nullableString(json['image_url']),
      price: _toInt(json['price']),
      durationDays: days < 1 ? 1 : days,
      facilities: rawFacilities
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      destinations: rawDestinations is List
          ? rawDestinations
              .whereType<Map<String, dynamic>>()
              .map(PrivateTripDestination.fromJson)
              .toList()
          : <PrivateTripDestination>[],
    );
  }
}

class PrivateTripUnit {
  final int id;
  final String name;
  final String? type;
  final String plateNumber;
  final int capacity;
  final int surcharge; // tambahan harga unit (0 = sudah termasuk paket)
  final String? imageUrl;
  final String? facilities;

  PrivateTripUnit({
    required this.id,
    required this.name,
    this.type,
    required this.plateNumber,
    required this.capacity,
    required this.surcharge,
    this.imageUrl,
    this.facilities,
  });

  factory PrivateTripUnit.fromJson(Map<String, dynamic> json) {
    return PrivateTripUnit(
      id: _toInt(json['id']),
      name: (json['vehicle_name'] ?? 'Unit Armada').toString(),
      type: _nullableString(json['vehicle_type']),
      plateNumber: (json['plate_number'] ?? '-').toString(),
      capacity: _toInt(json['capacity']),
      surcharge: _toInt(json['private_trip_surcharge']),
      imageUrl: _nullableString(json['image_url']),
      facilities: _nullableString(json['facilities']),
    );
  }
}

// Data yang diisi pelanggan di layar "Data Pemesanan"
class PrivateTripOrder {
  final String namaPemesan;
  final String noHp;
  final int jumlahPenumpang;
  final String titikJemput;
  final String linkMaps;
  // BARU: AREA - 'malang' atau 'surabaya'
  final String pickupArea;
  final DateTime tanggalJemput;
  final String jamJemput; // format HH:mm

  PrivateTripOrder({
    required this.namaPemesan,
    required this.noHp,
    required this.jumlahPenumpang,
    required this.titikJemput,
    required this.linkMaps,
    required this.pickupArea,
    required this.tanggalJemput,
    required this.jamJemput,
  });

  // BARU: AREA - label untuk ditampilkan ke pelanggan
  String get pickupAreaLabel {
    switch (pickupArea) {
      case 'malang':
        return 'Malang Raya';
      case 'surabaya':
        return 'Surabaya Raya';
      default:
        return '-';
    }
  }
}

// Hasil dari POST /mobile/private-trips/bookings
class PrivateTripBooking {
  final String bookingCode;
  final int totalAmount;
  final String bookingStatus;
  final String? paymentStatus;

  PrivateTripBooking({
    required this.bookingCode,
    required this.totalAmount,
    required this.bookingStatus,
    this.paymentStatus,
  });

  factory PrivateTripBooking.fromJson(Map<String, dynamic> json) {
    return PrivateTripBooking(
      bookingCode: (json['booking_code'] ?? '').toString(),
      totalAmount: _toInt(json['total_amount']),
      bookingStatus: (json['booking_status'] ?? 'pending').toString(),
      paymentStatus: json['payment_status']?.toString(),
    );
  }
}
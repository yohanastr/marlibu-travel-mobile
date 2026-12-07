class TripHistoryItem {
  final int id;
  final String bookingCode;
  final String status; // pending, confirmed, completed, cancelled, refunded
  final String originCity;
  final String destinationCity;
  final DateTime? departure;

  TripHistoryItem({
    required this.id,
    required this.bookingCode,
    required this.status,
    required this.originCity,
    required this.destinationCity,
    this.departure,
  });

  factory TripHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawDate = json['departure_datetime']?.toString();

    return TripHistoryItem(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      bookingCode: (json['booking_code'] ?? '').toString(),
      status: (json['status'] ?? json['booking_status'] ?? '').toString(),
      originCity: (json['origin_city'] ?? '-').toString(),
      destinationCity: (json['destination_city'] ?? '-').toString(),
      // Format dari server: "2026-09-02 08:00:00"
      departure: rawDate == null
          ? null
          : DateTime.tryParse(rawDate.replaceFirst(' ', 'T')),
    );
  }

  static const _bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// Contoh: "2 Sep 2026"
  String get formattedDate {
    final d = departure;
    if (d == null) return '-';
    return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
  }

  /// Label status untuk ditampilkan ke pengguna
  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'Selesai';
      case 'confirmed':
        return 'Dikonfirmasi';
      case 'pending':
        return 'Menunggu';
      case 'cancelled':
        return 'Dibatalkan';
      case 'refunded':
        return 'Dikembalikan';
      default:
        return status;
    }
  }
}

class ProfileSummary {
  final int totalTrips;
  final int privateTrips;
  final List<TripHistoryItem> history;

  ProfileSummary({
    required this.totalTrips,
    required this.privateTrips,
    required this.history,
  });

  factory ProfileSummary.fromJson(Map<String, dynamic> json) {
    final source = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;

    int parseInt(List<String> keys) {
      for (final key in keys) {
        final val = source[key];
        if (val == null) continue;
        if (val is int) return val;
        if (val is num) return val.toInt();
        final parsedInt = int.tryParse(val.toString().trim());
        if (parsedInt != null) return parsedInt;
        final parsedDouble = double.tryParse(val.toString().trim());
        if (parsedDouble != null) return parsedDouble.toInt();
      }
      return 0;
    }

    final dynamic rawHistory = source['history'] ?? source['riwayat'];
    final List<TripHistoryItem> list = rawHistory is List
        ? rawHistory
            .whereType()
            .map((e) => TripHistoryItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <TripHistoryItem>[];

    return ProfileSummary(
      totalTrips: parseInt([
        'total_trips',
        'totalTrips',
        'total_perjalanan',
        'total_bookings',
      ]),
      privateTrips: parseInt([
        'private_trips',
        'privateTrips',
        'total_private_trip',
        'private_bookings',
      ]),
      history: list,
    );
  }
}
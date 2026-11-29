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
      id: int.parse(json['id'].toString()),
      bookingCode: (json['booking_code'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      originCity: (json['origin_city'] ?? '-').toString(),
      destinationCity: (json['destination_city'] ?? '-').toString(),
      // Format dari server: "2026-09-02 08:00:00"
      departure: rawDate == null ? null : DateTime.tryParse(rawDate.replaceFirst(' ', 'T')),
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
    switch (status) {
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
    final list = (json['history'] as List? ?? [])
        .map((e) => TripHistoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return ProfileSummary(
      totalTrips: int.parse((json['total_trips'] ?? 0).toString()),
      privateTrips: int.parse((json['private_trips'] ?? 0).toString()),
      history: list,
    );
  }
}
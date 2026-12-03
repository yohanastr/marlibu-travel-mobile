class ScheduleModel {
  final int id;
  final int routeId;
  final int transportId;
  final String origin;
  final String destination;
  final String departureDate;
  final String departureTime;
  final String arrivalTime;
  final String durationText;
  final double price;
  final String vehicleName;
  final String plateNumber;
  final int totalSeats;
  final int availableSeats;

  ScheduleModel({
    required this.id,
    required this.routeId,
    required this.transportId,
    required this.origin,
    required this.destination,
    required this.departureDate,
    required this.departureTime,
    required this.arrivalTime,
    required this.durationText,
    required this.price,
    required this.vehicleName,
    required this.plateNumber,
    required this.totalSeats,
    required this.availableSeats,
  });

  static String _formatDatePart(String rawDateTime) {
    if (rawDateTime.isEmpty) return '';
    final parsed = DateTime.tryParse(rawDateTime)?.toLocal();
    if (parsed != null) {
      final y = parsed.year.toString().padLeft(4, '0');
      final m = parsed.month.toString().padLeft(2, '0');
      final d = parsed.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }
    if (rawDateTime.contains('T')) return rawDateTime.split('T').first;
    if (rawDateTime.contains(' ')) return rawDateTime.split(' ').first;
    return rawDateTime;
  }

  static String _formatTimePart(String rawDateTime) {
    if (rawDateTime.isEmpty) return '';
    final parsed = DateTime.tryParse(rawDateTime)?.toLocal();
    if (parsed != null) {
      final h = parsed.hour.toString().padLeft(2, '0');
      final min = parsed.minute.toString().padLeft(2, '0');
      return '$h:$min';
    }
    if (rawDateTime.contains('T')) {
      final timeRaw = rawDateTime.split('T').last;
      return timeRaw.length >= 5 ? timeRaw.substring(0, 5) : timeRaw;
    }
    if (rawDateTime.contains(' ')) {
      final timeRaw = rawDateTime.split(' ').last;
      return timeRaw.length >= 5 ? timeRaw.substring(0, 5) : timeRaw;
    }
    return rawDateTime;
  }

  static String _extractPlateNumber(Map<String, dynamic> json) {
    final nested = json['vehicle'] is Map
        ? Map<String, dynamic>.from(json['vehicle'] as Map)
        : (json['unit'] is Map
            ? Map<String, dynamic>.from(json['unit'] as Map)
            : (json['armada'] is Map
                ? Map<String, dynamic>.from(json['armada'] as Map)
                : const <String, dynamic>{}));

    for (final key in [
      'plate_number',
      'plateNumber',
      'plat_nomor',
      'platNomor',
      'license_plate',
      'licensePlate',
      'vehicle_plate',
      'no_polisi',
    ]) {
      final val = json[key] ?? nested[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return '';
  }

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    final rawDeparture =
        (json['departure_datetime'] ??
                json['departureDate'] ??
                json['departure_date'] ??
                json['tanggal'] ??
                '')
            .toString();

    final rawArrival =
        (json['arrival_datetime'] ??
                json['arrivalTime'] ??
                json['arrival_time'] ??
                json['jam_tiba'] ??
                '')
            .toString();

    final resolvedDate =
        (json['departure_date'] ??
                json['departureDate'] ??
                json['tanggal'] ??
                '')
            .toString()
            .trim();

    final resolvedTime =
        (json['departure_time'] ??
                json['departureTime'] ??
                json['jam_berangkat'] ??
                '')
            .toString()
            .trim();

    final seats =
        int.tryParse(
          (json['total_seats'] ??
                  json['quota'] ??
                  json['capacity'] ??
                  '0')
              .toString(),
        ) ??
        0;

    final available =
        int.tryParse(
          (json['available_seats'] ??
                  json['quota'] ??
                  json['capacity'] ??
                  seats)
              .toString(),
        ) ??
        seats;

    return ScheduleModel(
      id: int.tryParse((json['id'] ?? '0').toString()) ?? 0,
      routeId: int.tryParse((json['route_id'] ?? '0').toString()) ?? 0,
      transportId: int.tryParse((json['transport_id'] ?? '0').toString()) ?? 0,
      origin:
          (json['origin_city'] ?? json['origin'] ?? json['asal'] ?? '')
              .toString(),
      destination:
          (json['destination_city'] ??
                  json['destination'] ??
                  json['tujuan'] ??
                  '')
              .toString(),
      departureDate: resolvedDate.isNotEmpty
          ? resolvedDate
          : _formatDatePart(rawDeparture),
      departureTime: resolvedTime.isNotEmpty
          ? resolvedTime
          : _formatTimePart(rawDeparture),
      arrivalTime: rawArrival.isNotEmpty ? _formatTimePart(rawArrival) : '',
      durationText: (json['duration'] ?? json['durasi'] ?? '8 jam').toString(),
      price:
          double.tryParse((json['price'] ?? json['harga'] ?? '0').toString()) ??
          0.0,
      vehicleName:
          (json['vehicle_name'] ?? json['armada'] ?? 'Armada Travel')
              .toString(),
      plateNumber: _extractPlateNumber(json),
      totalSeats: seats,
      availableSeats: available,
    );
  }
}
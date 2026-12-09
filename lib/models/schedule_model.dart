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

  static int? _parseMinutes(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw > 0 ? raw : null;
    if (raw is num) return raw > 0 ? raw.round() : null;

    final str = raw.toString().trim().toLowerCase();
    if (str.isEmpty) return null;

    if (RegExp(r'^\d+$').hasMatch(str)) {
      final v = int.tryParse(str);
      return (v != null && v > 0) ? v : null;
    }

    int total = 0;
    final jamMatch = RegExp(r'(\d+)\s*jam').firstMatch(str);
    final mntMatch = RegExp(r'(\d+)\s*(?:mnt|menit)').firstMatch(str);
    if (jamMatch != null) total += (int.tryParse(jamMatch.group(1)!) ?? 0) * 60;
    if (mntMatch != null) total += int.tryParse(mntMatch.group(1)!) ?? 0;
    if (total > 0) return total;

    final digitsOnly = int.tryParse(str.replaceAll(RegExp(r'[^0-9]'), ''));
    return (digitsOnly != null && digitsOnly > 0) ? digitsOnly : null;
  }

  static String _formatDurationMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (hours > 0 && rem > 0) return '$hours jam $rem mnt';
    if (hours > 0) return '$hours jam';
    return '$rem mnt';
  }

  static String _computeArrivalFromDeparture(String departureTime, int minutes) {
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(departureTime.trim());
    if (match == null || minutes <= 0) return '';
    final depH = int.tryParse(match.group(1)!) ?? 0;
    final depM = int.tryParse(match.group(2)!) ?? 0;
    final totalMins = ((depH * 60 + depM + minutes) % 1440 + 1440) % 1440;
    final arrH = (totalMins ~/ 60).toString().padLeft(2, '0');
    final arrM = (totalMins % 60).toString().padLeft(2, '0');
    return '$arrH:$arrM';
  }

  factory ScheduleModel.fromJson(
    Map<String, dynamic> json, {
    Map<int, int>? routeDurationsById,
  }) {
    final routeMap = json['route'] is Map
        ? Map<String, dynamic>.from(json['route'] as Map)
        : const <String, dynamic>{};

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

    final finalDate = resolvedDate.isNotEmpty
        ? resolvedDate
        : _formatDatePart(rawDeparture);
    final finalDepartureTime = resolvedTime.isNotEmpty
        ? resolvedTime
        : _formatTimePart(rawDeparture);

    final routeId = int.tryParse(
          (json['route_id'] ?? routeMap['id'] ?? '0').toString(),
        ) ??
        0;

    final routeDurationFromMap =
        (routeId > 0 && routeDurationsById != null)
            ? routeDurationsById[routeId]
            : null;

    final rawDurationValue = json['estimated_duration'] ??
        json['duration_minutes'] ??
        json['estimasi_menit'] ??
        json['duration'] ??
        json['durasi'] ??
        routeMap['estimated_duration'] ??
        routeMap['duration_minutes'] ??
        routeDurationFromMap;

    final parsedMinutes = _parseMinutes(rawDurationValue);
    final resolvedDurationText = parsedMinutes != null
        ? _formatDurationMinutes(parsedMinutes)
        : (rawDurationValue != null &&
                rawDurationValue.toString().trim().isNotEmpty
            ? rawDurationValue.toString().trim()
            : '2 jam');

    final explicitArrival =
        rawArrival.isNotEmpty ? _formatTimePart(rawArrival) : '';
    final finalArrivalTime = explicitArrival.isNotEmpty
        ? explicitArrival
        : (parsedMinutes != null
            ? _computeArrivalFromDeparture(finalDepartureTime, parsedMinutes)
            : '');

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
      routeId: routeId,
      transportId: int.tryParse((json['transport_id'] ?? '0').toString()) ?? 0,
      origin:
          (json['origin_city'] ??
                  json['origin'] ??
                  json['asal'] ??
                  routeMap['origin_city'] ??
                  '')
              .toString(),
      destination:
          (json['destination_city'] ??
                  json['destination'] ??
                  json['tujuan'] ??
                  routeMap['destination_city'] ??
                  '')
              .toString(),
      departureDate: finalDate,
      departureTime: finalDepartureTime,
      arrivalTime: finalArrivalTime,
      durationText: resolvedDurationText,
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
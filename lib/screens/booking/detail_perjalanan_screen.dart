import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/schedule_model.dart';
import '../../services/api_config.dart';
import 'pilih_kursi_screen.dart';

typedef HeaderMap = Map<String, String>;

class DetailPerjalananScreen extends StatefulWidget {
  final ScheduleModel schedule;
  final String? origin;
  final String? destination;
  final String? date;

  const DetailPerjalananScreen({
    super.key,
    required this.schedule,
    this.origin,
    this.destination,
    this.date,
  });

  @override
  State<DetailPerjalananScreen> createState() => _DetailPerjalananScreenState();
}

class _DetailPerjalananScreenState extends State<DetailPerjalananScreen> {
  static String get _baseUrl => ApiConfig.baseUrl;

  final TextEditingController _keberangkatanController = TextEditingController();
  final TextEditingController _kedatanganController = TextEditingController();
  final Set<String> _kursiTerisi = {};
  bool _hasFetchedSeats = false;
  double? _fetchedTicketPrice;

  bool get _isFormValid =>
      _keberangkatanController.text.trim().isNotEmpty &&
      _kedatanganController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _keberangkatanController.addListener(() => setState(() {}));
    _kedatanganController.addListener(() => setState(() {}));
    _loadBookedSeatsCount();
    _loadSchedulePriceIfNeeded();
  }

  @override
  void dispose() {
    _keberangkatanController.dispose();
    _kedatanganController.dispose();
    super.dispose();
  }

  Future<String> _resolveToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        'token',
        'auth_token',
        'access_token',
        'jwt_token',
        'user_token',
      ]) {
        final saved = prefs.getString(key)?.trim();
        if (saved != null && saved.isNotEmpty) {
          return saved.replaceFirst(
            RegExp(r'^Bearer\s+', caseSensitive: false),
            '',
          );
        }
      }
    } catch (_) {}
    return '';
  }

  Future<HeaderMap> _headers() async {
    final headers = HeaderMap.from({
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    });
    final token = await _resolveToken();
    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri? _parseMapsUri(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return null;
    final withScheme =
        RegExp(r'^https?://', caseSensitive: false).hasMatch(t)
            ? t
            : 'https://$t';
    final uri = Uri.tryParse(withScheme);
    if (uri != null && uri.hasAuthority && uri.host.contains('.')) {
      return uri;
    }
    return null;
  }

  Future<void> _openMapsLink(String raw) async {
    final uri = _parseMapsUri(raw);
    if (uri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Link Google Maps belum valid',
            style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white),
          ),
          backgroundColor: const Color(0xFFE53E3E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      final headers = await _headers();
      await http
          .post(
            Uri.parse('$_baseUrl/utils/open-url'),
            headers: headers,
            body: jsonEncode({'url': uri.toString()}),
          )
          .timeout(const Duration(seconds: 3));
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Link: ${uri.toString()}',
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0A64BC),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _normalizeKey(dynamic value) {
    return (value ?? '')
        .toString()
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  (String, String) _extractScheduleDateTimeKeys(Map source) {
    final rawDt = (source['departure_datetime'] ??
            source['departureDatetime'] ??
            source['schedule_datetime'] ??
            source['datetime'] ??
            '')
        .toString()
        .trim();

    final datePart = (source['departure_date'] ??
            source['departureDate'] ??
            source['tanggal_berangkat'] ??
            source['date'] ??
            '')
        .toString()
        .trim();

    final timePart = (source['departure_time'] ??
            source['departureTime'] ??
            source['jam_berangkat'] ??
            source['time'] ??
            '')
        .toString()
        .trim();

    String dateKey = '';
    String timeKey = '';

    final parsedFromDt = DateTime.tryParse(rawDt.replaceFirst(' ', 'T'));
    if (parsedFromDt != null) {
      final y = parsedFromDt.year.toString().padLeft(4, '0');
      final m = parsedFromDt.month.toString().padLeft(2, '0');
      final d = parsedFromDt.day.toString().padLeft(2, '0');
      final hh = parsedFromDt.hour.toString().padLeft(2, '0');
      final mm = parsedFromDt.minute.toString().padLeft(2, '0');
      dateKey = '$y-$m-$d';
      timeKey = '$hh:$mm';
    } else if (rawDt.isNotEmpty) {
      final cleanedDt = rawDt.toLowerCase().replaceAll('t', ' ');
      final parts = cleanedDt.split(RegExp(r'\s+'));
      if (parts.isNotEmpty && parts[0].length >= 8) {
        dateKey = parts[0];
      }
      if (parts.length > 1 && parts[1].length >= 4) {
        final hm = parts[1].split(':');
        if (hm.length >= 2) {
          timeKey = '${hm[0].padLeft(2, '0')}:${hm[1].substring(0, 2)}';
        }
      }
    }

    if (dateKey.isEmpty && datePart.isNotEmpty) {
      final parsedDate = DateTime.tryParse(datePart);
      if (parsedDate != null) {
        final y = parsedDate.year.toString().padLeft(4, '0');
        final m = parsedDate.month.toString().padLeft(2, '0');
        final d = parsedDate.day.toString().padLeft(2, '0');
        dateKey = '$y-$m-$d';
      } else if (datePart.length >= 8) {
        dateKey = datePart.substring(0, 10);
      }
    }

    if (timeKey.isEmpty && timePart.isNotEmpty) {
      final hm = timePart.split(':');
      if (hm.length >= 2) {
        timeKey = '${hm[0].padLeft(2, '0')}:${hm[1].substring(0, 2)}';
      }
    }

    final dateTimeKey = (dateKey.isNotEmpty && timeKey.isNotEmpty)
        ? '$dateKey $timeKey'
        : dateKey;
    return (dateKey, dateTimeKey);
  }

  Map _mergeScheduleContext(Map item) {
    final merged = Map<dynamic, dynamic>.from(item);
    for (final nestedKey in ['schedule', 'jadwal', 'booking', 'trip']) {
      if (item[nestedKey] is Map) {
        merged.addAll(item[nestedKey] as Map);
      }
    }
    if (item['vehicle'] is Map) {
      final vMap = item['vehicle'] as Map;
      merged['vehicle_id'] ??= vMap['id'] ?? vMap['vehicle_id'];
      merged['vehicle_name'] ??=
          vMap['name'] ?? vMap['vehicle_name'] ?? vMap['armada'];
    }
    return merged;
  }

  bool _matchesCurrentScheduleContext(Map rawItem) {
    final item = _mergeScheduleContext(rawItem);
    final dyn = widget.schedule as dynamic;

    final int targetScheduleId = widget.schedule.id;
    final dynamic rawScheduleId =
        item['schedule_id'] ?? item['scheduleId'] ?? item['jadwal_id'];
    if (targetScheduleId > 0 &&
        rawScheduleId != null &&
        rawScheduleId.toString().trim().isNotEmpty) {
      final parsedId = int.tryParse(rawScheduleId.toString().trim());
      if (parsedId != null && parsedId != targetScheduleId) {
        return false;
      }
    }

    dynamic targetVehicleId;
    String targetVehicleName = '';
    try {
      targetVehicleId = dyn?.vehicleId ??
          dyn?.vehicle_id ??
          dyn?.armadaId ??
          dyn?.armada_id ??
          dyn?.vehicle?.id;
      targetVehicleName = _normalizeKey(
        dyn?.vehicleName ??
            dyn?.vehicle_name ??
            dyn?.armada ??
            dyn?.vehicle?.name ??
            dyn?.vehicle?.vehicleName,
      );
    } catch (_) {}

    final dynamic itemVehicleId =
        item['vehicle_id'] ?? item['vehicleId'] ?? item['armada_id'];
    if (targetVehicleId != null &&
        targetVehicleId.toString().trim().isNotEmpty &&
        itemVehicleId != null &&
        itemVehicleId.toString().trim().isNotEmpty) {
      if (targetVehicleId.toString().trim() != itemVehicleId.toString().trim()) {
        return false;
      }
    }

    final itemVehicleName = _normalizeKey(
      item['vehicle_name'] ??
          item['vehicleName'] ??
          item['armada'] ??
          item['name'],
    );
    if (targetVehicleName.isNotEmpty &&
        itemVehicleName.isNotEmpty &&
        targetVehicleName != itemVehicleName) {
      return false;
    }

    final targetOrigin = _normalizeKey(
      widget.schedule.origin.isNotEmpty ? widget.schedule.origin : widget.origin,
    );
    final targetDest = _normalizeKey(
      widget.schedule.destination.isNotEmpty
          ? widget.schedule.destination
          : widget.destination,
    );

    final itemOrigin = _normalizeKey(
      item['origin_city'] ?? item['originCity'] ?? item['origin'] ?? item['asal'],
    );
    final itemDest = _normalizeKey(
      item['destination_city'] ??
          item['destinationCity'] ??
          item['destination'] ??
          item['tujuan'],
    );

    if (targetOrigin.isNotEmpty &&
        itemOrigin.isNotEmpty &&
        targetOrigin != itemOrigin) {
      return false;
    }
    if (targetDest.isNotEmpty && itemDest.isNotEmpty && targetDest != itemDest) {
      return false;
    }

    final targetPool = <dynamic, dynamic>{
      'departure_date': widget.schedule.departureDate.isNotEmpty
          ? widget.schedule.departureDate
          : widget.date,
      'departure_time': widget.schedule.departureTime,
    };
    try {
      targetPool['departure_datetime'] =
          dyn?.departureDatetime ?? dyn?.departure_datetime;
    } catch (_) {}

    final (targetDate, targetDateTime) = _extractScheduleDateTimeKeys(targetPool);
    final (itemDate, itemDateTime) = _extractScheduleDateTimeKeys(item);

    if (targetDateTime.contains(' ') && itemDateTime.contains(' ')) {
      if (targetDateTime != itemDateTime) {
        return false;
      }
    } else if (targetDate.isNotEmpty && itemDate.isNotEmpty) {
      if (targetDate != itemDate) {
        return false;
      }
    }

    return true;
  }

  void _extractSeatsFromNode(dynamic node, Set<String> target) {
    if (node == null) return;
    if (node is List) {
      for (final item in node) {
        if (item is Map && !_matchesCurrentScheduleContext(item)) {
          continue;
        }
        _extractSeatsFromNode(item, target);
      }
      return;
    }
    if (node is int) {
      if (node > 0) target.add(node.toString());
      return;
    }
    if (node is String) {
      final cleaned = node.trim();
      if (cleaned.isEmpty) return;
      for (final match in RegExp(r'\d+').allMatches(cleaned)) {
        target.add(int.parse(match.group(0)!).toString());
      }
      return;
    }
    if (node is Map) {
      if (!_matchesCurrentScheduleContext(node)) {
        return;
      }

      final status = (node['status'] ??
              node['booking_status'] ??
              node['payment_status'] ??
              node['seat_status'] ??
              '')
          .toString()
          .toLowerCase();
      final isInactive = status == 'cancelled' ||
          status == 'canceled' ||
          status == 'rejected' ||
          status == 'ditolak' ||
          status == 'dibatalkan' ||
          status == 'refunded' ||
          status == 'available' ||
          status == 'tersedia' ||
          status == 'kosong';

      for (final key in [
        'booked_seats',
        'occupied_seats',
        'unavailable_seats',
        'taken_seats',
        'seats',
        'seat_numbers',
        'bookings',
        'data',
      ]) {
        if (node.containsKey(key) && node[key] != null) {
          _extractSeatsFromNode(node[key], target);
        }
      }
      for (final key in ['seat_number', 'seat', 'nomor_kursi', 'no_kursi']) {
        if (node.containsKey(key) && node[key] != null && !isInactive) {
          _extractSeatsFromNode(node[key], target);
        }
      }
    }
  }

  Future<void> _loadBookedSeatsCount() async {
    final int scheduleId = widget.schedule.id;
    if (scheduleId <= 0) return;

    final foundSeats = <String>{};
    final headers = await _headers();

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/schedules/$scheduleId/seats'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final payload = decoded is Map && decoded.containsKey('data')
            ? decoded['data']
            : decoded;
        _extractSeatsFromNode(payload, foundSeats);
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _kursiTerisi
        ..clear()
        ..addAll(foundSeats);
      _hasFetchedSeats = true;
    });
  }

  Future<void> _loadSchedulePriceIfNeeded() async {
    if (_resolveTicketPriceFromModel(widget.schedule) > 0) return;
    final int scheduleId = widget.schedule.id;
    if (scheduleId <= 0) return;

    try {
      final headers = await _headers();
      final response = await http
          .get(
            Uri.parse('$_baseUrl/schedules/$scheduleId'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final price = _extractPriceFromMap(decoded);
          if (price > 0 && mounted) {
            setState(() => _fetchedTicketPrice = price);
          }
        }
      }
    } catch (_) {}
  }

  int _parseMinutesFromBackendValue(dynamic raw) {
    if (raw == null) return 0;
    if (raw is int) return raw > 0 ? raw : 0;
    if (raw is num) return raw > 0 ? raw.round() : 0;

    final text = raw.toString().trim().toLowerCase();
    if (text.isEmpty || text == '-') return 0;

    if (RegExp(r'^\d+$').hasMatch(text)) {
      return int.tryParse(text) ?? 0;
    }

    int total = 0;
    final jamMatch = RegExp(r'(\d+)\s*jam').firstMatch(text);
    final mntMatch = RegExp(r'(\d+)\s*(?:mnt|menit)').firstMatch(text);
    if (jamMatch != null) total += (int.tryParse(jamMatch.group(1)!) ?? 0) * 60;
    if (mntMatch != null) total += int.tryParse(mntMatch.group(1)!) ?? 0;
    if (total > 0) return total;

    return int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  int _resolveBackendDurationMinutes(ScheduleModel s) {
    final dyn = s as dynamic;
    try {
      final raw = dyn?.estimatedDuration ??
          dyn?.estimated_duration ??
          dyn?.durationMinutes ??
          dyn?.duration_minutes ??
          dyn?.estimasiMenit ??
          dyn?.estimasi_menit;
      final parsed = _parseMinutesFromBackendValue(raw);
      if (parsed > 0) return parsed;
    } catch (_) {}

    return _parseMinutesFromBackendValue(s.durationText);
  }

  String _formatDurationText(ScheduleModel s) {
    final mins = _resolveBackendDurationMinutes(s);
    if (mins > 0) {
      final hours = mins ~/ 60;
      final rem = mins % 60;
      if (hours > 0 && rem > 0) return '$hours jam $rem mnt';
      if (hours > 0) return '$hours jam';
      return '$rem mnt';
    }
    return s.durationText.trim().isNotEmpty ? s.durationText.trim() : '-';
  }

  String _resolveArrivalTime(ScheduleModel s, String depTime) {
    if (s.arrivalTime.trim().isNotEmpty) {
      return s.arrivalTime.trim();
    }
    final mins = _resolveBackendDurationMinutes(s);
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(depTime);
    if (mins > 0 && match != null) {
      final depH = int.tryParse(match.group(1)!) ?? 0;
      final depM = int.tryParse(match.group(2)!) ?? 0;
      final totalMins = ((depH * 60 + depM + mins) % 1440 + 1440) % 1440;
      final arrH = (totalMins ~/ 60).toString().padLeft(2, '0');
      final arrM = (totalMins % 60).toString().padLeft(2, '0');
      return '$arrH:$arrM';
    }
    return '-';
  }

  String _cityCode(String city) {
    final c = city.trim();
    if (c.isEmpty) return 'TRV';
    return c.length <= 3 ? c.toUpperCase() : c.substring(0, 3).toUpperCase();
  }

  double _parsePriceValue(dynamic raw) {
    if (raw == null) return 0;
    if (raw is num) return raw.isFinite ? raw.toDouble() : 0;
    final str = raw.toString().trim();
    if (str.isEmpty) return 0;
    final normalized = str.contains(',') && !str.contains('.')
        ? str.replaceAll(',', '.')
        : str.replaceAll(',', '');
    final parsed = double.tryParse(normalized);
    if (parsed != null && parsed.isFinite) return parsed;
    final cleaned = str.replaceAll(RegExp(r'[^\d.-]'), '').trim();
    if (cleaned.isEmpty) return 0;
    return double.tryParse(cleaned) ?? 0;
  }

  double _extractPriceFromMap(Map map) {
    const keys = [
      'ticket_price',
      'ticketPrice',
      'price_per_seat',
      'pricePerSeat',
      'seat_price',
      'seatPrice',
      'harga_per_kursi',
      'hargaPerKursi',
      'harga_tiket',
      'hargaTiket',
      'price',
      'harga',
      'fare',
      'tarif',
    ];
    for (final k in keys) {
      if (map.containsKey(k) && map[k] != null) {
        final p = _parsePriceValue(map[k]);
        if (p > 0) return p;
      }
    }
    for (final nested in ['schedule', 'jadwal', 'route', 'rute', 'data', 'raw']) {
      if (map[nested] is Map) {
        final p = _extractPriceFromMap(map[nested] as Map);
        if (p > 0) return p;
      }
    }
    return 0;
  }

  double _resolveTicketPriceFromModel(ScheduleModel s) {
    final dyn = s as dynamic;
    try {
      final candidates = [
        dyn?.ticketPrice,
        dyn?.ticket_price,
        dyn?.pricePerSeat,
        dyn?.price_per_seat,
        dyn?.seatPrice,
        dyn?.seat_price,
        dyn?.price,
        dyn?.hargaPerKursi,
        dyn?.harga_per_kursi,
        dyn?.hargaTiket,
        dyn?.harga_tiket,
        dyn?.harga,
        dyn?.fare,
        dyn?.tarif,
      ];
      for (final val in candidates) {
        final parsed = _parsePriceValue(val);
        if (parsed > 0) return parsed;
      }
    } catch (_) {}

    try {
      final jsonMap = dyn?.toJson();
      if (jsonMap is Map) {
        final p = _extractPriceFromMap(jsonMap);
        if (p > 0) return p;
      }
    } catch (_) {}

    try {
      final mapVal = dyn?.toMap();
      if (mapVal is Map) {
        final p = _extractPriceFromMap(mapVal);
        if (p > 0) return p;
      }
    } catch (_) {}

    return 0;
  }

  double _resolveTicketPrice(ScheduleModel s) {
    final fromModel = _resolveTicketPriceFromModel(s);
    if (fromModel > 0) return fromModel;
    if (_fetchedTicketPrice != null && _fetchedTicketPrice! > 0) {
      return _fetchedTicketPrice!;
    }
    return 0;
  }

  String _formatRupiah(double amount) {
    final s = amount.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp ${buf.toString()}';
  }

  String _formatKursiTersedia(ScheduleModel s) {
    final int total = s.totalSeats > 0 ? s.totalSeats : 11;
    final int avail = _hasFetchedSeats
        ? (total - _kursiTerisi.length).clamp(0, total)
        : (s.availableSeats < 0 ? 0 : s.availableSeats).clamp(0, total);
    return '$avail Dari $total';
  }

  Future<void> _handlePilihKursi() async {
    if (!_isFormValid) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(LucideIcons.circleAlert, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Lengkapi data perjalanan terlebih dahulu',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFE53E3E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PilihKursiScreen(
          schedule: widget.schedule,
          titikKeberangkatan: _keberangkatanController.text.trim(),
          titikKedatangan: _kedatanganController.text.trim(),
        ),
      ),
    );
    if (mounted) {
      _loadBookedSeatsCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.schedule;
    final origin = s.origin.isNotEmpty
        ? s.origin
        : ((widget.origin ?? '').isNotEmpty ? widget.origin! : 'Keberangkatan');
    final dest = s.destination.isNotEmpty
        ? s.destination
        : ((widget.destination ?? '').isNotEmpty
            ? widget.destination!
            : 'Tujuan');
    final depTime = s.departureTime.isNotEmpty ? s.departureTime : '-';
    final arrTime = _resolveArrivalTime(s, depTime);
    final durationLabel = _formatDurationText(s);
    final date = s.departureDate.isNotEmpty
        ? s.departureDate
        : ((widget.date ?? '').isNotEmpty ? widget.date! : '-');
    final kursi = _formatKursiTersedia(s);
    final hargaPerOrang = _resolveTicketPrice(s);
    final bool hasDepartureLink =
        _parseMapsUri(_keberangkatanController.text) != null;
    final bool hasArrivalLink =
        _parseMapsUri(_kedatanganController.text) != null;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: Colors.black,
            size: 26,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Detail Perjalanan',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F1FA),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    spreadRadius: 2,
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Text(
                        depTime,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: const Color(0xFF4A5568),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _cityCode(origin),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: const Color(0xFF0A64BC),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        origin,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: const Color(0xFF718096),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          durationLabel,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                            color: const Color(0xFF4A5568),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF0A64BC),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 2,
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(
                                LucideIcons.car,
                                color: Color(0xFF0A64BC),
                                size: 20,
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 2,
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF8A3D),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          date,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                            color: const Color(0xFF4A5568),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        arrTime,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: const Color(0xFF4A5568),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _cityCode(dest),
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: const Color(0xFF0A64BC),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dest,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: const Color(0xFF718096),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // TITIK KEBERANGKATAN (LINK GOOGLE MAPS)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.link,
                    color: Color(0xFF0A64BC),
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Titik Keberangkatan (Link Google Maps)',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF718096),
                          ),
                        ),
                        TextField(
                          controller: _keberangkatanController,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            color: hasDepartureLink
                                ? const Color(0xFF0A64BC)
                                : const Color(0xFF2D3748),
                            decoration: hasDepartureLink
                                ? TextDecoration.underline
                                : TextDecoration.none,
                            decorationColor: const Color(0xFF0A64BC),
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.only(top: 4),
                            border: InputBorder.none,
                            hintText: 'Masukkan Link Google Maps',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFFA0AEC0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasDepartureLink)
                    IconButton(
                      onPressed: () =>
                          _openMapsLink(_keberangkatanController.text),
                      icon: const Icon(
                        LucideIcons.externalLink,
                        color: Color(0xFF0A64BC),
                        size: 18,
                      ),
                      tooltip: 'Buka Link Google Maps',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // TITIK KEDATANGAN (LINK GOOGLE MAPS)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.flag,
                    color: Color(0xFFE53E3E),
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Titik Kedatangan (Link Google Maps)',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF718096),
                          ),
                        ),
                        TextField(
                          controller: _kedatanganController,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            color: hasArrivalLink
                                ? const Color(0xFF0A64BC)
                                : const Color(0xFF2D3748),
                            decoration: hasArrivalLink
                                ? TextDecoration.underline
                                : TextDecoration.none,
                            decorationColor: const Color(0xFF0A64BC),
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.only(top: 4),
                            border: InputBorder.none,
                            hintText: 'Masukkan Link Google Maps',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFFA0AEC0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasArrivalLink)
                    IconButton(
                      onPressed: () => _openMapsLink(_kedatanganController.text),
                      icon: const Icon(
                        LucideIcons.externalLink,
                        color: Color(0xFF0A64BC),
                        size: 18,
                      ),
                      tooltip: 'Buka Link Google Maps',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.armchair,
                    color: Color(0xFF718096),
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kursi Tersedia',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF718096),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        kursi,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: const Color(0xFF2D3748),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.timer,
                    color: Color(0xFFED64A6),
                    size: 22,
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Durasi Perjalanan',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF718096),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        durationLabel,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: const Color(0xFF2D3748),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Harga Perorang',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF718096),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatRupiah(hargaPerOrang),
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: const Color(0xFF1A202C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),

            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _handlePilihKursi,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isFormValid
                      ? const Color(0xFFFF852D)
                      : const Color(0xFFCBD5E1),
                  foregroundColor:
                      _isFormValid ? Colors.white : const Color(0xFF64748B),
                  elevation: _isFormValid ? 2 : 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Pilih Kursi',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
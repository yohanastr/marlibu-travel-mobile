import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/schedule_model.dart';
import 'ringkasan_booking_screen.dart';

typedef HeaderMap = Map<String, String>;

class PilihKursiScreen extends StatefulWidget {
  final ScheduleModel? schedule;
  final String? titikKeberangkatan;
  final String? titikKedatangan;
  final String? authToken;

  const PilihKursiScreen({
    super.key,
    this.schedule,
    this.titikKeberangkatan,
    this.titikKedatangan,
    this.authToken,
  });

  @override
  State<PilihKursiScreen> createState() => _PilihKursiScreenState();
}

class _PilihKursiScreenState extends State<PilihKursiScreen> {
  static const String _baseUrl = 'http://localhost:5001/api';

  final Set<String> _kursiTerisi = {};
  final Set<String> _kursiDipilih = {};
  bool _isLoadingSeats = true;

  @override
  void initState() {
    super.initState();
    _loadBookedSeatsFromBackend();
  }

  Future<String> _resolveToken() async {
    final direct = (widget.authToken ?? '').trim();
    if (direct.isNotEmpty) {
      return direct.replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in ['token', 'auth_token', 'access_token', 'jwt_token', 'user_token']) {
        final saved = prefs.getString(key)?.trim();
        if (saved != null && saved.isNotEmpty) {
          return saved.replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '');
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

  int get _totalKursiArmada {
    final dyn = widget.schedule as dynamic;
    int? rawCapacity;
    try {
      final v = dyn?.totalSeats ??
          dyn?.total_seats ??
          dyn?.seatCapacity ??
          dyn?.seat_capacity ??
          dyn?.capacity ??
          dyn?.vehicle?.totalSeats ??
          dyn?.vehicle?.total_seats ??
          dyn?.vehicle?.capacity;
      if (v is int) {
        rawCapacity = v;
      } else if (v != null) {
        rawCapacity = int.tryParse(v.toString());
      }
    } catch (_) {}

    if (rawCapacity != null && rawCapacity > 0) {
      return rawCapacity;
    }

    String vehicleLabel = '';
    try {
      vehicleLabel = [
        dyn?.vehicleName ?? '',
        dyn?.vehicle_name ?? '',
        dyn?.vehicleType ?? '',
        dyn?.vehicle_type ?? '',
        dyn?.armada ?? '',
        dyn?.vehicle?.name ?? '',
        dyn?.vehicle?.vehicleName ?? '',
        dyn?.vehicle?.type ?? '',
      ].join(' ').toLowerCase();
    } catch (_) {}

    if (vehicleLabel.contains('hiace')) {
      return 11;
    }
    return 11;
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
      merged['vehicle_name'] ??= vMap['name'] ?? vMap['vehicle_name'] ?? vMap['armada'];
    }
    return merged;
  }

  bool _matchesCurrentScheduleContext(Map rawItem) {
    final item = _mergeScheduleContext(rawItem);
    final dyn = widget.schedule as dynamic;

    final int? targetScheduleId = widget.schedule?.id;
    final dynamic rawScheduleId =
        item['schedule_id'] ?? item['scheduleId'] ?? item['jadwal_id'];
    if (targetScheduleId != null &&
        targetScheduleId > 0 &&
        rawScheduleId != null &&
        rawScheduleId.toString().trim().isNotEmpty) {
      final parsedId = int.tryParse(rawScheduleId.toString().trim());
      if (parsedId != null && parsedId == targetScheduleId) {
        return true;
      }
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
      item['vehicle_name'] ?? item['vehicleName'] ?? item['armada'] ?? item['name'],
    );
    if (targetVehicleName.isNotEmpty &&
        itemVehicleName.isNotEmpty &&
        targetVehicleName != itemVehicleName) {
      return false;
    }

    String targetOrigin = '';
    String targetDest = '';
    final targetPool = <dynamic, dynamic>{};
    try {
      targetOrigin = _normalizeKey(
        dyn?.originCity ?? dyn?.origin_city ?? dyn?.origin ?? dyn?.asal,
      );
      targetDest = _normalizeKey(
        dyn?.destinationCity ??
            dyn?.destination_city ??
            dyn?.destination ??
            dyn?.tujuan,
      );
      targetPool['departure_datetime'] =
          dyn?.departureDatetime ?? dyn?.departure_datetime;
      targetPool['departure_date'] = dyn?.departureDate ?? dyn?.departure_date;
      targetPool['departure_time'] = dyn?.departureTime ?? dyn?.departure_time;
    } catch (_) {}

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

  Future<void> _loadBookedSeatsFromBackend() async {
    final int? scheduleId = widget.schedule?.id;
    if (scheduleId == null || scheduleId <= 0) {
      if (!mounted) return;
      setState(() {
        _kursiTerisi.clear();
        _isLoadingSeats = false;
      });
      return;
    }

    final foundSeats = <String>{};
    final headers = await _headers();

    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/schedules/$scheduleId/seats'), headers: headers)
          .timeout(const Duration(seconds: 6));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final payload = decoded is Map && decoded.containsKey('data')
            ? decoded['data']
            : decoded;
        _extractSeatsFromNode(payload, foundSeats);
      }
    } catch (_) {}

    if (foundSeats.isEmpty) {
      try {
        final bookingsRes = await http
            .get(Uri.parse('$_baseUrl/bookings'), headers: headers)
            .timeout(const Duration(seconds: 6));
        if (bookingsRes.statusCode >= 200 && bookingsRes.statusCode < 300) {
          final decoded = jsonDecode(bookingsRes.body);
          final payload = decoded is Map && decoded.containsKey('data')
              ? decoded['data']
              : decoded;
          _extractSeatsFromNode(payload, foundSeats);
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _kursiTerisi
        ..clear()
        ..addAll(foundSeats);
      _kursiDipilih.removeWhere((seat) => _kursiTerisi.contains(seat));
      _isLoadingSeats = false;
    });
  }

  int get _hargaPerKursi {
    final p = widget.schedule?.price ?? 0;
    return p > 0 ? p.round() : 150000;
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  void _toggleKursi(String nomorKursi) {
    if (_kursiTerisi.contains(nomorKursi)) return;
    setState(() {
      if (_kursiDipilih.contains(nomorKursi)) {
        _kursiDipilih.remove(nomorKursi);
      } else {
        _kursiDipilih.add(nomorKursi);
      }
    });
  }

  List<Widget> _buildSeatRows() {
    final int total = _totalKursiArmada;
    final List<Widget> rows = [];

    if (total >= 1) {
      rows.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSeatWidget('1'),
            _buildDriverWidget(),
          ],
        ),
      );
    }

    int current = 2;
    while (current <= total) {
      final List<Widget> rowSeats = [];
      for (int col = 0; col < 3; col++) {
        if (current <= total) {
          rowSeats.add(_buildSeatWidget(current.toString()));
          current++;
        } else {
          rowSeats.add(const SizedBox(width: 66, height: 56));
        }
      }
      rows.add(const SizedBox(height: 24));
      rows.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: rowSeats,
        ),
      );
    }

    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final bool hasSelected = _kursiDipilih.isNotEmpty;
    final int totalHarga = _kursiDipilih.length * _hargaPerKursi;

    final sortedSelected = _kursiDipilih.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Pilih Kursi',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoadingSeats
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFFF8A3D)),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 56),
                          Container(
                            padding: const EdgeInsets.fromLTRB(26, 18, 26, 32),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F8FA),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.08),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    'Depan Kendaraan',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF4A5568),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                ..._buildSeatRows(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLegendItem(
                                color: const Color(0xFFE8F1FA),
                                label: 'Tersedia',
                              ),
                              const SizedBox(height: 10),
                              _buildLegendItem(
                                color: const Color(0xFF0A66C2),
                                label: 'Dipilih',
                              ),
                              const SizedBox(height: 10),
                              _buildLegendItem(
                                color: const Color(0xFFFF9B50),
                                label: 'Terisi',
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                hasSelected
                                    ? 'Pilih Kursi: ${sortedSelected.join(', ')}'
                                    : 'Pilih Kursi:',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            ),
                            if (hasSelected)
                              Text(
                                _formatRupiah(totalHarga),
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: hasSelected
                                  ? const Color(0xFFFF8A3D)
                                  : const Color(0xFFCCCCCC),
                              disabledBackgroundColor: const Color(0xFFCCCCCC),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            onPressed: hasSelected
                                ? () async {
                                    final token = await _resolveToken();
                                    if (!context.mounted) return;
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RingkasanBookingScreen(
                                          schedule: widget.schedule,
                                          titikKeberangkatan:
                                              widget.titikKeberangkatan,
                                          titikKedatangan:
                                              widget.titikKedatangan,
                                          selectedSeats: sortedSelected
                                              .map(int.parse)
                                              .toList(),
                                          hargaPerKursi: _hargaPerKursi,
                                          authToken: token.isNotEmpty
                                              ? token
                                              : widget.authToken,
                                        ),
                                      ),
                                    );
                                    if (mounted) {
                                      _loadBookedSeatsFromBackend();
                                    }
                                  }
                                : null,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Lanjut Ke Ringkasan',
                                  style: GoogleFonts.poppins(
                                    color: hasSelected
                                        ? Colors.white
                                        : const Color(0xFF334155),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15.5,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  LucideIcons.arrowRight,
                                  size: 20,
                                  color: hasSelected
                                      ? Colors.white
                                      : const Color(0xFF334155),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDriverWidget() {
    return Container(
      width: 66,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Center(child: Text('👨‍✈️', style: TextStyle(fontSize: 26))),
    );
  }

  Widget _buildLegendItem({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 15,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF4A5568),
          ),
        ),
      ],
    );
  }

  Widget _buildSeatWidget(String nomorKursi) {
    final bool isOccupied = _kursiTerisi.contains(nomorKursi);
    final bool isSelected = _kursiDipilih.contains(nomorKursi);

    Color bgColor = const Color(0xFFE8F1FA);
    Color textColor = const Color(0xFF2D3748);

    if (isOccupied) {
      bgColor = const Color(0xFFFF9B50);
    } else if (isSelected) {
      bgColor = const Color(0xFF0A66C2);
      textColor = Colors.white;
    }

    return GestureDetector(
      onTap: () => _toggleKursi(nomorKursi),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 66,
        height: 56,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            nomorKursi,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
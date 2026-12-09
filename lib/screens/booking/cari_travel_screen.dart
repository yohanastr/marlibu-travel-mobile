import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/schedule_model.dart';
import '../../services/schedule_service.dart';
import 'detail_perjalanan_screen.dart';

class CariTravelScreen extends StatefulWidget {
  final String? origin;
  final String? destination;
  final String? date;
  final int? passengers;

  const CariTravelScreen({
    super.key,
    this.origin,
    this.destination,
    this.date,
    this.passengers,
  });

  @override
  State<CariTravelScreen> createState() => _CariTravelScreenState();
}

class _CariTravelScreenState extends State<CariTravelScreen> {
  final ScheduleService _scheduleService = ScheduleService();

  bool _isLoading = true;
  String? _errorMessage;
  bool _showAllSchedules = false;
  List<ScheduleModel> _allSchedules = [];

  @override
  void initState() {
    super.initState();
    _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _scheduleService.searchSchedules(
        origin: widget.origin,
        destination: widget.destination,
        date: widget.date,
      );
      if (!mounted) return;
      setState(() {
        _allSchedules = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  String _normalizeText(String? value) {
    return (value ?? '').trim().toLowerCase();
  }

  String _normalizeDateKey(String? raw) {
    final text = (raw ?? '').trim();
    if (text.isEmpty) return '';

    final isoMatch = RegExp(r'(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
    if (isoMatch != null) {
      return '${isoMatch.group(1)}-${isoMatch.group(2)}-${isoMatch.group(3)}';
    }

    final dmyMatch = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(text);
    if (dmyMatch != null) {
      final d = dmyMatch.group(1)!.padLeft(2, '0');
      final m = dmyMatch.group(2)!.padLeft(2, '0');
      final y = dmyMatch.group(3)!;
      return '$y-$m-$d';
    }

    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      final y = parsed.year.toString().padLeft(4, '0');
      final m = parsed.month.toString().padLeft(2, '0');
      final d = parsed.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }

    return text.toLowerCase();
  }

  bool _matchesSelectedDate(ScheduleModel item, String selectedDate) {
    final target = _normalizeDateKey(selectedDate);
    if (target.isEmpty) return true;

    final itemDate = _normalizeDateKey(item.departureDate);
    if (itemDate == target) return true;

    // Fallback jika user hanya memilih angka tanggal (misalnya "30")
    if (RegExp(r'^\d{1,2}$').hasMatch(target)) {
      final dayOnly = int.tryParse(target);
      final parsedItem = DateTime.tryParse(item.departureDate);
      if (parsedItem != null && dayOnly != null) {
        return parsedItem.day == dayOnly;
      }
      final parts = itemDate.split('-');
      if (parts.length == 3) {
        return (int.tryParse(parts[2]) ?? -1) == dayOnly;
      }
    }

    return false;
  }

  List<ScheduleModel> get _filteredSchedules {
    if (_showAllSchedules) return _allSchedules;

    final originFilter = _normalizeText(widget.origin);
    final destinationFilter = _normalizeText(widget.destination);
    final dateFilter = (widget.date ?? '').trim();

    return _allSchedules.where((item) {
      final itemOrigin = _normalizeText(item.origin);
      final itemDestination = _normalizeText(item.destination);

      final originOk =
          originFilter.isEmpty || itemOrigin.contains(originFilter);
      final destinationOk =
          destinationFilter.isEmpty ||
          itemDestination.contains(destinationFilter);
      final dateOk = _matchesSelectedDate(item, dateFilter);

      return originOk && destinationOk && dateOk;
    }).toList();
  }

  String _formatDurationText(String rawDuration) {
    final trimmed = rawDuration.trim();
    if (trimmed.isEmpty) return '-';

    final onlyDigits = RegExp(r'^\d+$').firstMatch(trimmed);
    if (onlyDigits != null) {
      final mins = int.tryParse(trimmed) ?? 0;
      if (mins <= 0) return '-';
      final hours = mins ~/ 60;
      final rem = mins % 60;
      if (hours > 0 && rem > 0) return '$hours jam $rem mnt';
      if (hours > 0) return '$hours jam';
      return '$rem mnt';
    }

    return trimmed;
  }

  String _formatRupiah(double price) {
    final intVal = price.round();
    final str = intVal.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return 'Rp$buf';
  }

  @override
  Widget build(BuildContext context) {
    final schedules = _filteredSchedules;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            LucideIcons.chevronLeft,
            color: Colors.black,
            size: 26,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Keberangkatan yang Tersedia',
              style: GoogleFonts.poppins(
                color: Colors.black,
                fontWeight: FontWeight.w600,
                fontSize: 16.5,
              ),
            ),
            Text(
              'Perjalanan nyaman, harga bersahabat',
              style: GoogleFonts.poppins(
                color: const Color(0xFF64748B),
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
      body: _buildBody(schedules),
    );
  }

  Widget _buildBody(List<ScheduleModel> schedules) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFF8A3D)),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8A3D),
                ),
                onPressed: _loadSchedules,
                child: Text(
                  'Coba Lagi',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (schedules.isEmpty) {
      final originLabel =
          (widget.origin ?? '').trim().isEmpty ? '-' : widget.origin!.trim();
      final destinationLabel =
          (widget.destination ?? '').trim().isEmpty
              ? '-'
              : widget.destination!.trim();
      final dateLabel =
          (widget.date ?? '').trim().isEmpty ? '-' : widget.date!.trim();

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tidak ada jadwal untuk rute $originLabel -> $destinationLabel ($dateLabel).',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8A3D),
                ),
                onPressed: () {
                  setState(() {
                    _showAllSchedules = true;
                  });
                },
                child: Text(
                  'Tampilkan Semua Jadwal',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSchedules,
      color: const Color(0xFFFF8A3D),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        itemCount: schedules.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final item = schedules[index];
          return _buildScheduleCard(context, item);
        },
      ),
    );
  }

  Widget _buildScheduleCard(BuildContext context, ScheduleModel item) {
    final originText = item.origin.isNotEmpty ? item.origin : '-';
    final destinationText = item.destination.isNotEmpty
        ? item.destination
        : '-';
    final dateText = item.departureDate.isNotEmpty ? item.departureDate : '-';
    final timeText = item.departureTime.isNotEmpty ? item.departureTime : '-';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keberangkatan',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      originText,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tujuan',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      destinationText,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20, color: Color(0xFFE2E8F0)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.calendar,
                        size: 15,
                        color: Color(0xFF475569),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dateText,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(left: 21),
                    child: Text(
                      _formatDurationText(item.durationText),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.clock,
                        size: 15,
                        color: Color(0xFF475569),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Berangkat : $timeText',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(left: 21),
                    child: Text(
                      'Armada : ${item.vehicleName}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatRupiah(item.price),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 36,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF8A3D),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailPerjalananScreen(
                              schedule: item,
                              origin: widget.origin,
                              destination: widget.destination,
                              date: widget.date,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'Booking',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
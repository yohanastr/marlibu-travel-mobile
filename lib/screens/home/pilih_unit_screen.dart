
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/private_trip_model.dart';
import '../../services/private_trip_service.dart';
import '../../utils/format_helper.dart';
import 'ringkasan_private_trip_screen.dart';

class PilihUnitScreen extends StatefulWidget {
  final PrivateTripCity city;
  final PrivateTripOrder order;

  const PilihUnitScreen({
    super.key,
    required this.city,
    required this.order,
  });

  @override
  State<PilihUnitScreen> createState() => _PilihUnitScreenState();
}

class _PilihUnitScreenState extends State<PilihUnitScreen> {
  static const Color primaryBlue = Color(0xFF0077CC);
  static const Color lightBlue = Color(0xFFE8F1FA);
  static const Color orange = Color(0xFFFF8A3D);
  static const Color backgroundColor = Color(0xFFFAFAFA);
  static const Color textColor = Color(0xFF4A5568);

  final PrivateTripService _service = PrivateTripService();

  int? _selectedIndex;
  bool _isLoading = true;
  String? _errorMessage;

  List<PrivateTripUnit> _daftarUnit = [];

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  // ============================================================
  // MENGAMBIL DATA UNIT DARI BACKEND
  // ============================================================

  Future<void> _loadUnits() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedIndex = null;
    });

    try {
      final units = await _service.getUnits(
        widget.order.jumlahPenumpang,
      );

      if (!mounted) return;

      setState(() {
        _daftarUnit = units;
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

  // ============================================================
  // LANJUT KE RINGKASAN BOOKING
  // ============================================================

  void _lanjutKeRingkasan() {
    final index = _selectedIndex;

    if (index == null || _daftarUnit.isEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Silakan pilih unit kendaraan terlebih dahulu',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFFE53E3E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
      );

      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RingkasanPrivateTripScreen(
          city: widget.city,
          order: widget.order,
          unit: _daftarUnit[index],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD UTAMA
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,

      // HEADER MENGIKUTI DATA PEMESANAN
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left_rounded,
            color: Colors.black,
            size: 28,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Pilih Kendaraan',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),

      // BODY DAN TOMBOL STICKY
      body: Column(
        children: [
          Expanded(
            child: _buildBodyContent(),
          ),

          // ==================================================
          // TOMBOL BAWAH STICKY
          // ==================================================

          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              20,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              border: Border(
                top: BorderSide(
                  color: Colors.grey.shade200,
                  width: 1,
                ),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _lanjutKeRingkasan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lanjut ke Ringkasan Booking',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BODY CONTENT
  // ============================================================

  Widget _buildBodyContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryBlue,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: Colors.grey.shade500,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadUnits,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Coba Lagi',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_daftarUnit.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadUnits,
        color: primaryBlue,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          children: [
            const SizedBox(height: 110),
            Icon(
              Icons.directions_car_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              'Tidak ada kendaraan yang cukup untuk '
              '${widget.order.jumlahPenumpang} penumpang.\n'
              'Kurangi jumlah penumpang atau coba lagi nanti.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: textColor,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUnits,
      color: primaryBlue,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20,
        ),
        children: [
          // INFORMASI JUMLAH PENUMPANG
          Padding(
            padding: const EdgeInsets.only(
              left: 2,
              bottom: 16,
            ),
            child: Text(
              'Menampilkan kendaraan untuk '
              '${widget.order.jumlahPenumpang} penumpang',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: textColor,
              ),
            ),
          ),

          // DAFTAR UNIT
          ...List.generate(
            _daftarUnit.length,
            (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: _buildUnitCard(index),
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARD KENDARAAN
  // ============================================================

  Widget _buildUnitCard(int index) {
    final unit = _daftarUnit[index];

    final bool isSelected = _selectedIndex == index;

    final tipe = unit.type ?? 'Armada Travel';
    final fasilitas = unit.facilities ?? 'AC · Charger';

    final hargaText = unit.surcharge == 0
        ? 'Termasuk paket'
        : '+ ${FormatHelper.rupiah(unit.surcharge)}';

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? primaryBlue
                : Colors.transparent,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              spreadRadius: 2,
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // GAMBAR KENDARAAN
            Container(
              width: double.infinity,
              height: 110,
              decoration: BoxDecoration(
                color: lightBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: unit.imageUrl == null
                    ? const Icon(
                        Icons.directions_car_filled_rounded,
                        size: 58,
                        color: primaryBlue,
                      )
                    : Image.network(
                        unit.imageUrl!,
                        height: 90,
                        fit: BoxFit.contain,
                        errorBuilder: (
                          context,
                          error,
                          stackTrace,
                        ) {
                          return const Icon(
                            Icons.directions_car_filled_rounded,
                            size: 58,
                            color: primaryBlue,
                          );
                        },
                      ),
              ),
            ),

            const SizedBox(height: 14),

            // INFORMASI KENDARAAN DAN HARGA
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit.name,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        '${unit.plateNumber} · $tipe',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: textColor,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        fasilitas,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // KAPASITAS
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: lightBlue,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '${unit.capacity} Kursi',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: primaryBlue,
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // HARGA TAMBAHAN
                    Text(
                      hargaText,
                      textAlign: TextAlign.right,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: unit.surcharge == 0
                            ? const Color(0xFF16A34A)
                            : textColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // INDIKATOR UNIT DIPILIH
            if (isSelected) ...[
              const SizedBox(height: 14),
              Divider(
                height: 1,
                color: Colors.grey.shade200,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 16,
                    color: primaryBlue,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Kendaraan Dipilih',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: primaryBlue,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

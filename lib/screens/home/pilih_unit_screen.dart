import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/transport_model.dart';
import '../../services/transport_service.dart';
import 'titik_jemput_private_trip_screen.dart';

typedef UnitKendaraan = Map<String, dynamic>;

class PilihUnitScreen extends StatefulWidget {
  final String namaKota;
  final String hargaPaketText;
  final int hargaPaketAngka;
  final List<String> destinasiDipilih;

  const PilihUnitScreen({
    super.key,
    this.namaKota = 'Yogyakarta',
    this.hargaPaketText = 'Rp. 1.200.000',
    this.hargaPaketAngka = 1200000,
    this.destinasiDipilih = const ['Borobudur', 'Malioboro'],
  });

  @override
  State<PilihUnitScreen> createState() => _PilihUnitScreenState();
}

class _PilihUnitScreenState extends State<PilihUnitScreen> {
  final TransportService _transportService = TransportService();

  int? _selectedIndex;
  bool _isLoading = true;
  String? _errorMessage;
  List<UnitKendaraan> _daftarUnit = [];

  @override
  void initState() {
    super.initState();
    _loadUnitsFromBackend();
  }

  // Format angka ke Rupiah (contoh: 50000 -> Rp 50.000)
  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final reverseIndex = str.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  // Mengambil data dari GET /api/transports dan menyesuaikan formatnya untuk UI
  Future<void> _loadUnitsFromBackend() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedIndex = null;
    });

    try {
      final List<TransportModel> transports =
          await _transportService.getTransports(onlyAvailable: true);

      final mappedUnits = transports.map((t) {
        final hargaInt = t.pricePerDay.round();
        final tipeText = (t.type != null && t.type!.isNotEmpty)
            ? t.type!
            : 'Armada Travel';

        return <String, dynamic>{
          'id': t.id,
          'nama': t.name,
          'plat': t.plateNumber,
          'tipe': tipeText,
          'detail': '${t.plateNumber} · $tipeText',
          'fasilitas': 'AC · Charger · Snack',
          'kursi': '${t.capacity} Kursi',
          'harga': _formatRupiah(hargaInt),
          'hargaAngka': hargaInt,
          'imageUrl': t.imageUrl ?? '',
        };
      }).toList();

      if (!mounted) return;
      setState(() {
        _daftarUnit = mappedUnits;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat data kendaraan: $e';
        _isLoading = false;
      });
    }
  }

  void _lanjutKeDetailPenjemputan() {
    if (_selectedIndex == null || _daftarUnit.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan pilih unit kendaraan terlebih dahulu'),
        ),
      );
      return;
    }

    final unitTerpilih = _daftarUnit[_selectedIndex!];
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TitikJemputPrivateTripScreen(
          namaKota: widget.namaKota,
          hargaPaketAngka: widget.hargaPaketAngka,
          destinasiDipilih: widget.destinasiDipilih,
          unit: unitTerpilih,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER "< Pilih Kendaraan" (Disamakan dengan gaya HomeScreen)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 20, 10),
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Colors.black87,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Pilih Kendaraan',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. DAFTAR KARTU UNIT KENDARAAN (DINAMIS DARI BACKEND)
            Expanded(
              child: _buildBodyContent(),
            ),

            // 3. BUTTON BAWAH: LANJUT KE DETAIL PENJEMPUTAN
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200, width: 1.0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: _lanjutKeDetailPenjemputan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF852D),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shadowColor: const Color(0xFFFF852D).withOpacity(0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Lanjut ke Detail Penjemputan',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBodyContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF0077CC),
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
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadUnitsFromBackend,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0077CC),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Coba Lagi',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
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
        onRefresh: _loadUnitsFromBackend,
        color: const Color(0xFF0077CC),
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                'Belum ada unit kendaraan yang tersedia.',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUnitsFromBackend,
      color: const Color(0xFF0077CC),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
        itemCount: _daftarUnit.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) => _buildUnitCard(index),
      ),
    );
  }

  Widget _buildUnitCard(int index) {
    final unit = _daftarUnit[index];
    final bool isSelected = _selectedIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEBF3FC) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF0077CC) : Colors.grey.shade400,
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            // Gambar Unit Kendaraan
            Container(
              height: 96,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.75)
                    : const Color(0xFFEBF3FC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Image.network(
                  unit['imageUrl'],
                  height: 86,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.directions_car_filled_rounded,
                      size: 60,
                      color: Color(0xFF0077CC),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Detail Kendaraan & Harga
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unit['nama'],
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0077CC),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unit['detail'],
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unit['fasilitas'],
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBF3FC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF0077CC).withOpacity(0.25),
                        ),
                      ),
                      child: Text(
                        unit['kursi'],
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0077CC),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      unit['harga'],
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../payment/pilih_metode_bayar_screen.dart';

typedef UnitKendaraan = Map<String, dynamic>;

class RingkasanPrivateTripScreen extends StatefulWidget {
  final String namaKota;
  final int hargaPaketAngka;
  final List<String> destinasiDipilih;
  final UnitKendaraan unit;
  final String titikJemput;
  final String linkMaps;
  final DateTime? tanggalJemput;
  final String jamJemput;

  const RingkasanPrivateTripScreen({
    super.key,
    required this.namaKota,
    required this.hargaPaketAngka,
    required this.destinasiDipilih,
    required this.unit,
    this.titikJemput = 'Titik Jemput',
    this.linkMaps = '',
    this.tanggalJemput,
    this.jamJemput = '08:00 WIB',
  });

  @override
  State<RingkasanPrivateTripScreen> createState() =>
      _RingkasanPrivateTripScreenState();
}

class _RingkasanPrivateTripScreenState
    extends State<RingkasanPrivateTripScreen> {
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hpController = TextEditingController();
  final TextEditingController _promoController = TextEditingController();

  late DateTime _tanggalTrip;
  int _jumlahPeserta = 2;
  double _diskonPersen = 0.0;
  String? _promoInfo;

  @override
  void initState() {
    super.initState();
    _tanggalTrip =
        widget.tanggalJemput ?? DateTime.now().add(const Duration(days: 3));
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  String _formatRupiah(int angka) {
    final str = angka.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final reverseIndex = str.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  String _formatTanggal(DateTime date) {
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  void _cekKodePromo(String val) {
    final kode = val.trim().toUpperCase();
    setState(() {
      if (kode == 'WEEKEND20') {
        _diskonPersen = 0.20;
        _promoInfo = 'Diskon 20% berhasil diterapkan!';
      } else if (kode == 'NEWYEAR') {
        _diskonPersen = 0.50;
        _promoInfo = 'Diskon 50% berhasil diterapkan!';
      } else {
        _diskonPersen = 0.0;
        _promoInfo = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final int hargaUnit = widget.unit['hargaAngka'] as int;
    final int subtotalPaket = widget.hargaPaketAngka * _jumlahPeserta;
    final int subtotal = subtotalPaket + hargaUnit;
    final int potongan = (subtotal * _diskonPersen).round();
    final int totalBayar = subtotal - potongan;

    final String daftarDestinasiText = widget.destinasiDipilih.isEmpty
        ? 'Semua Destinasi Unggulan'
        : widget.destinasiDipilih.join(', ');

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER "< Ringkasan Booking" (Disamakan dengan gaya HomeScreen)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 20, 10),
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Colors.black87,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Ringkasan Booking',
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

            // KONTEN KARTU RINGKASAN
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  children: [
                    // CARD 1: PAKET & TITIK JEMPUT PRIVATE TRIP
                    _buildCardContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Paket & Penjemputan Private Trip',
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0077CC),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.jamJemput,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    Text(
                                      'JEMPUT',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF0077CC),
                                      ),
                                    ),
                                    Text(
                                      widget.titikJemput,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Column(
                                  children: [
                                    Text(
                                      'Private Trip',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    const Icon(
                                      Icons.directions_car_outlined,
                                      size: 20,
                                      color: Color(0xFF0077CC),
                                    ),
                                    Container(
                                      width: 72,
                                      height: 1.5,
                                      margin: const EdgeInsets.symmetric(
                                          vertical: 4),
                                      color: const Color(0xFF0077CC),
                                    ),
                                    Text(
                                      _formatTanggal(_tanggalTrip),
                                      style: GoogleFonts.poppins(
                                        fontSize: 10.5,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Tujuan',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    Text(
                                      widget.namaKota
                                          .substring(0, 3)
                                          .toUpperCase(),
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF0077CC),
                                      ),
                                    ),
                                    Text(
                                      widget.namaKota,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Divider(height: 20, color: Colors.grey.shade300),
                          Text(
                            'Destinasi: $daftarDestinasiText',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.black87,
                            ),
                          ),
                          if (widget.linkMaps.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Maps: ${widget.linkMaps}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: const Color(0xFF0077CC),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // CARD 2: KENDARAAN & KAPASITAS
                    _buildCardContainer(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kendaraan & Kapasitas',
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0077CC),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.unit['nama'],
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.unit['plat'],
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Kapasitas',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEBF3FC),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFF0077CC)
                                        .withOpacity(0.25),
                                  ),
                                ),
                                child: Text(
                                  widget.unit['kursi'],
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF0077CC),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // CARD 3: DATA PEMESAN & KODE PROMO
                    _buildCardContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Data Pemesan',
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0077CC),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Nama Lengkap',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _buildTextField(
                            controller: _namaController,
                            hint: 'Masukkan nama lengkap',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Nomor HP',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _buildTextField(
                            controller: _hpController,
                            hint: 'Masukkan nomor HP',
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 12),

                          // Jumlah Peserta
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Jumlah Peserta',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: _jumlahPeserta > 1
                                        ? () =>
                                            setState(() => _jumlahPeserta--)
                                        : null,
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                      color: Color(0xFF0077CC),
                                    ),
                                  ),
                                  Text(
                                    '$_jumlahPeserta Orang',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        setState(() => _jumlahPeserta++),
                                    icon: const Icon(
                                      Icons.add_circle_outline_rounded,
                                      color: Color(0xFF0077CC),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Masukkan Kode Promo
                          Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: Text(
                                  'Masukkan Kode Promo',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 5,
                                child: Container(
                                  height: 40,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEBF3FC),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.grey.shade400,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: TextField(
                                    controller: _promoController,
                                    onChanged: _cekKodePromo,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      color: Colors.black87,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Cth : WEEKEND20',
                                      hintStyle: GoogleFonts.poppins(
                                        fontSize: 10.5,
                                        color: Colors.grey.shade600,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 11),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_promoInfo != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              _promoInfo!,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF16A34A),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // CARD 4: RINCIAN HARGA
                    _buildCardContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rincian Harga',
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0077CC),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Paket ${widget.namaKota} ($_jumlahPeserta Orang)',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                _formatRupiah(subtotalPaket),
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Unit ${widget.unit['nama']}',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                _formatRupiah(hargaUnit),
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          if (potongan > 0) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Diskon Promo',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    color: const Color(0xFF16A34A),
                                  ),
                                ),
                                Text(
                                  '- ${_formatRupiah(potongan)}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF16A34A),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          Divider(height: 20, color: Colors.grey.shade300),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total',
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                _formatRupiah(totalBayar),
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0077CC),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // SYARAT DAN KETENTUAN (Disamakan dengan card promo #EBF3FC di HomeScreen)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBF3FC),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF0077CC).withOpacity(0.20),
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: Color(0xFF0077CC),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Syarat dan Ketentuan Private Trip berlaku',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // TOMBOL LANJUT KE PEMBAYARAN (Disamakan dengan tombol Cari Keberangkatan di HomeScreen)
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () {
                          if (_namaController.text.trim().isEmpty ||
                              _hpController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Harap isi Nama Lengkap dan Nomor HP terlebih dahulu',
                                ),
                              ),
                            );
                            return;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PilihMetodeBayarScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF852D),
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor:
                              const Color(0xFFFF852D).withOpacity(0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Lanjut ke Pembayaran',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade400, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade400, width: 1.0),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: GoogleFonts.poppins(
          fontSize: 11.5,
          color: Colors.black87,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
            fontSize: 11.5,
            color: Colors.grey.shade600,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}
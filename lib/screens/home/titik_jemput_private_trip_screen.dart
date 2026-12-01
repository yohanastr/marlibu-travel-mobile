import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../models/private_trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/format_helper.dart';
import 'pilih_unit_screen.dart';

class TitikJemputPrivateTripScreen extends StatefulWidget {
  final PrivateTripCity city;

  const TitikJemputPrivateTripScreen({super.key, required this.city});

  @override
  State<TitikJemputPrivateTripScreen> createState() =>
      _TitikJemputPrivateTripScreenState();
}

class _TitikJemputPrivateTripScreenState
    extends State<TitikJemputPrivateTripScreen> {
  static const int _maxPenumpang = 30;

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hpController = TextEditingController();
  final TextEditingController _lokasiController = TextEditingController();
  final TextEditingController _linkMapsController = TextEditingController();

  int _jumlahPenumpang = 1;
  DateTime _tanggalJemput = DateTime.now().add(const Duration(days: 3));
  TimeOfDay _jamJemput = const TimeOfDay(hour: 8, minute: 0);

  // ===== VALIDASI =====
  String get _hp => _hpController.text.trim();

  bool get _isHpNumeric => RegExp(r'^[0-9]+$').hasMatch(_hp);

  // Error di bawah kolom HP (muncul begitu user mengetik)
  String? get _hpError {
    if (_hp.isEmpty) return null;
    if (!_isHpNumeric) return 'Nomor HP hanya boleh berisi angka';
    if (_hp.length < 9) return 'Nomor HP minimal 9 digit';
    return null;
  }

  // Pesan untuk field pertama yang belum valid (null = semua valid)
  String? get _firstError {
    if (_namaController.text.trim().isEmpty) {
      return 'Masukkan nama lengkap terlebih dahulu';
    }
    if (_hp.isEmpty) {
      return 'Masukkan nomor HP terlebih dahulu';
    }
    if (_hpError != null) {
      return _hpError;
    }
    if (_lokasiController.text.trim().isEmpty) {
      return 'Masukkan titik penjemputan terlebih dahulu';
    }
    if (_linkMapsController.text.trim().isEmpty) {
      return 'Masukkan link Google Maps terlebih dahulu';
    }
    return null;
  }

  bool get _isFormValid => _firstError == null;

  @override
  void initState() {
    super.initState();

    // Isi otomatis nama & HP bila data user tersedia
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _namaController.text = (user['name'] ?? '').toString();
      _hpController.text = (user['phone'] ?? '')
          .toString()
          .replaceAll(RegExp(r'[^0-9]'), '');
    }

    _namaController.addListener(_onChanged);
    _hpController.addListener(_onChanged);
    _lokasiController.addListener(_onChanged);
    _linkMapsController.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    _lokasiController.dispose();
    _linkMapsController.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalJemput,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (picked != null) {
      setState(() => _tanggalJemput = picked);
    }
  }

  Future<void> _pilihJam() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _jamJemput,
    );
    if (picked != null) {
      setState(() => _jamJemput = picked);
    }
  }

  void _handleLanjut() {
    final error = _firstError;

    if (error != null) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(LucideIcons.circleAlert,
                  color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  error,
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final order = PrivateTripOrder(
      namaPemesan: _namaController.text.trim(),
      noHp: _hp,
      jumlahPenumpang: _jumlahPenumpang,
      titikJemput: _lokasiController.text.trim(),
      linkMaps: _linkMapsController.text.trim(),
      tanggalJemput: _tanggalJemput,
      jamJemput: FormatHelper.jamApi(_jamJemput),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PilihUnitScreen(city: widget.city, order: order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft,
              color: Colors.black, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Data Pemesanan',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // CARD HEADER RINGKAS
            _buildHeaderCard(),
            const SizedBox(height: 22),

            // NAMA LENGKAP
            _buildInputCard(
              icon: const Icon(Icons.person_outline_rounded,
                  color: Color(0xFF0077CC), size: 28),
              label: 'Nama Lengkap',
              hint: 'Masukkan nama lengkap',
              controller: _namaController,
              keyboardType: TextInputType.name,
            ),
            const SizedBox(height: 18),

            // NOMOR HP
            _buildInputCard(
              icon: const Icon(Icons.phone_outlined,
                  color: Color(0xFF16A34A), size: 28),
              label: 'Nomor HP',
              hint: 'Contoh: 081234567890',
              controller: _hpController,
              keyboardType: TextInputType.phone,
              inputFormatters: [LengthLimitingTextInputFormatter(15)],
              errorText: _hpError,
            ),
            const SizedBox(height: 18),

            // JUMLAH PENUMPANG
            _buildInfoCard(
              icon: const Icon(Icons.groups_outlined,
                  color: Color(0xFF718096), size: 28),
              label: 'Jumlah Penumpang',
              value: '$_jumlahPenumpang Orang',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: _jumlahPenumpang > 1
                        ? () => setState(() => _jumlahPenumpang--)
                        : null,
                    child: Icon(
                      Icons.remove_circle_outline_rounded,
                      size: 28,
                      color: _jumlahPenumpang > 1
                          ? const Color(0xFF0077CC)
                          : Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _jumlahPenumpang < _maxPenumpang
                        ? () => setState(() => _jumlahPenumpang++)
                        : null,
                    child: Icon(
                      Icons.add_circle_outline_rounded,
                      size: 28,
                      color: _jumlahPenumpang < _maxPenumpang
                          ? const Color(0xFF0077CC)
                          : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // TITIK PENJEMPUTAN
            _buildInputCard(
              icon: const Icon(LucideIcons.mapPin,
                  color: Color(0xFFE53E3E), size: 28),
              label: 'Titik Penjemputan',
              hint: 'Contoh: Stasiun Malang / Alamat Rumah',
              controller: _lokasiController,
              keyboardType: TextInputType.streetAddress,
            ),
            const SizedBox(height: 18),

            // LINK GOOGLE MAPS
            _buildInputCard(
              icon: const Icon(Icons.link_rounded,
                  color: Color(0xFF0077CC), size: 28),
              label: 'Link Google Maps',
              hint: 'Masukkan Link Google Maps',
              controller: _linkMapsController,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 18),

            // TANGGAL PENJEMPUTAN
            _buildInfoCard(
              icon: const Icon(Icons.calendar_month_outlined,
                  color: Color(0xFF0077CC), size: 28),
              label: 'Tanggal Penjemputan',
              value: FormatHelper.tanggal(_tanggalJemput),
              trailing: _ubahText(),
              onTap: _pilihTanggal,
            ),
            const SizedBox(height: 18),

            // JAM PENJEMPUTAN
            _buildInfoCard(
              icon: const Icon(LucideIcons.timer,
                  color: Color(0xFFED64A6), size: 28),
              label: 'Jam Penjemputan',
              value: '${FormatHelper.jamApi(_jamJemput)} WIB',
              trailing: _ubahText(),
              onTap: _pilihJam,
            ),

            const SizedBox(height: 45),

            // HARGA PAKET
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      spreadRadius: 2,
                      blurRadius: 15,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'Harga Paket ${widget.city.cityName}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4A5568),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      FormatHelper.rupiah(widget.city.price),
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      'Belum termasuk tambahan unit',
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // TOMBOL (tetap bisa diklik untuk menampilkan pesan validasi)
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isFormValid
                      ? const Color(0xFFFF8A3D)
                      : const Color(0xFFD1D5DB),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _handleLanjut,
                child: Text(
                  'Pilih Kendaraan',
                  style: GoogleFonts.poppins(
                    color:
                        _isFormValid ? Colors.white : const Color(0xFF4A5568),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Header biru muda seperti Detail Perjalanan reguler
  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F1FA),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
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
                FormatHelper.jamApi(_jamJemput),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF4A5568),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'JEMPUT',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF0077CC),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Lokasi Anda',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                  color: const Color(0xFF4A5568),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              child: Column(
                children: [
                  Text(
                    widget.city.durasiLabel,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: const Color(0xFF4A5568),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0077CC),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Expanded(
                        child: Divider(color: Colors.white, thickness: 2.5),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6.0),
                        child: Icon(
                          LucideIcons.car,
                          color: Color(0xFF3182CE),
                          size: 22,
                        ),
                      ),
                      const Expanded(
                        child: Divider(color: Colors.white, thickness: 2.5),
                      ),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF8A3D),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    FormatHelper.tanggal(_tanggalJemput),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: const Color(0xFF4A5568),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Column(
            children: [
              Text(
                'Private',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF4A5568),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.city.shortCode,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: const Color(0xFF0077CC),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.city.cityName,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                  color: const Color(0xFF4A5568),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ubahText() {
    return Text(
      'Ubah',
      style: GoogleFonts.poppins(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: const Color(0xFFFF8A3D),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          spreadRadius: 2,
          blurRadius: 15,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  Widget _buildInputCard({
    required Widget icon,
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? errorText,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF4A5568),
                  ),
                ),
                const SizedBox(height: 2),
                TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF0077CC),
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey.shade400,
                      fontWeight: FontWeight.normal,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                  ),
                ),
                if (errorText != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.circleAlert,
                          size: 14,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            errorText,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required Widget icon,
    required String label,
    required String value,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF4A5568),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}
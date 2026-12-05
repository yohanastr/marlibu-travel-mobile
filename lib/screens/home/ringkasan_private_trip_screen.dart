import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/private_trip_model.dart';
import '../../services/private_trip_service.dart';
import '../../utils/format_helper.dart';
import '../payment/pilih_metode_bayar_screen.dart';

class RingkasanPrivateTripScreen extends StatefulWidget {
  final PrivateTripCity city;
  final PrivateTripOrder order;
  final PrivateTripUnit unit;

  const RingkasanPrivateTripScreen({
    super.key,
    required this.city,
    required this.order,
    required this.unit,
  });

  @override
  State<RingkasanPrivateTripScreen> createState() =>
      _RingkasanPrivateTripScreenState();
}

class _RingkasanPrivateTripScreenState
    extends State<RingkasanPrivateTripScreen> {
  final PrivateTripService _service = PrivateTripService();

  bool _isAgreed = false;
  bool _showSubmitError = false;
  bool _isSubmitting = false;

  // BARU: state promo
  final TextEditingController _promoController = TextEditingController();
  bool _isApplyingPromo = false;
  String? _appliedPromoCode;
  int _discountAmount = 0;
  String? _promoMessage;
  bool _promoIsError = false;

  int get _hargaPaket => widget.city.price;
  int get _tambahanUnit => widget.unit.surcharge;
  int get _totalHarga => _hargaPaket + _tambahanUnit;

  // BARU: total setelah diskon (tampilan saja; angka resmi dari server)
  int get _totalBayar =>
      (_totalHarga - _discountAmount).clamp(0, _totalHarga).toInt();

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  // BARU: hapus promo yang sedang dipakai
  void _clearPromo({bool clearInput = true}) {
    setState(() {
      _appliedPromoCode = null;
      _discountAmount = 0;
      _promoMessage = null;
      _promoIsError = false;
      if (clearInput) _promoController.clear();
    });
  }

  // BARU: cek kode promo ke server
  Future<void> _applyPromo() async {
    if (_isApplyingPromo) return;

    final code = _promoController.text.trim().toUpperCase();

    if (code.isEmpty) {
      setState(() {
        _appliedPromoCode = null;
        _discountAmount = 0;
        _promoMessage = 'Ketik dulu kode promonya ya.';
        _promoIsError = true;
      });
      return;
    }

    setState(() {
      _isApplyingPromo = true;
      _promoMessage = null;
      _promoIsError = false;
    });

    try {
      final result = await _service.validatePromo(
        code: code,
        subtotal: _totalHarga,
      );

      if (!mounted) return;

      setState(() {
        _isApplyingPromo = false;
        _appliedPromoCode = result.code.toUpperCase();
        _discountAmount = result.discountAmount;
        _promoMessage =
            'Promo ${result.code.toUpperCase()} berhasil dipakai.';
        _promoIsError = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isApplyingPromo = false;
        _appliedPromoCode = null;
        _discountAmount = 0;
        _promoMessage = e.toString();
        _promoIsError = true;
      });
    }
  }

  // Syarat & ketentuan khusus privat trip
  String get _syaratText {
    final items = <String>[
      'Kendaraan dan driver digunakan khusus untuk rombongan Anda',
      'Driver menjemput sesuai titik, tanggal, dan jam yang dipesan',
      if (widget.city.isMultiDay)
        'Biaya hotel/penginapan belum termasuk dalam paket',
      'Biaya di luar fasilitas ditanggung penumpang',
      'Pembatalan dan pengembalian dana mengikuti kebijakan refund (pengembalian dana 75% dari total pesanan)',
      'Dilarang membawa hewan/barang berbau yang mengganggu kenyamanan',
      'Konfirmasi titik jemput serta tujuan sudah sesuai',
    ];
    return items.map((e) => '• $e').join('\n');
  }

  // Membuat booking di backend, lalu lanjut ke pilih metode pembayaran
  Future<void> _handleLanjut() async {
    if (_isSubmitting) return;

    if (!_isAgreed) {
      setState(() => _showSubmitError = true);
      return;
    }

    setState(() {
      _showSubmitError = false;
      _isSubmitting = true;
    });

    try {
      final booking = await _service.createBooking(
        city: widget.city,
        unit: widget.unit,
        order: widget.order,
        promoCode: _appliedPromoCode,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PilihMetodeBayarScreen(
            totalBayar: FormatHelper.rupiah(booking.totalAmount),
            kodeBooking: booking.bookingCode,
            isPrivateTrip: true,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String destinasiText = widget.city.destinations.isEmpty
        ? 'Semua destinasi unggulan'
        : widget.city.destinations.map((d) => d.name).join(', ');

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
          'Ringkasan Booking',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          // 1. Rute & Penjemputan
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardTitle('Rute Perjalanan'),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _cityCol(
                        widget.order.jamJemput,
                        'JEMPUT',
                        widget.order.titikJemput,
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          widget.city.durasiLabel,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF4A5568),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Icon(
                          LucideIcons.car,
                          color: Color(0xFF3182CE),
                          size: 20,
                        ),
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          height: 2,
                          width: 70,
                          color: const Color(0xFF3182CE),
                        ),
                        Text(
                          FormatHelper.tanggal(widget.order.tanggalJemput),
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: const Color(0xFF4A5568),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: _cityCol(
                        'Tujuan',
                        widget.city.shortCode,
                        widget.city.cityName,
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(),
                ),
                Text(
                  'Destinasi: $destinasiText',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Maps: ${widget.order.linkMaps}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF0077CC),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Kendaraan & Kapasitas
          _card(
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _cardTitle('Kendaraan & Kapasitas'),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.unit.name}\n${widget.unit.plateNumber}',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Kapasitas\n${widget.unit.capacity} Kursi',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Data Pemesan (hanya dibaca)
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardTitle('Data Pemesan'),
                const SizedBox(height: 12),
                _infoRow('Nama Lengkap', widget.order.namaPemesan),
                _infoRow('Nomor HP', widget.order.noHp),
                _infoRow(
                  'Jumlah Penumpang',
                  '${widget.order.jumlahPenumpang} Orang',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3b. BARU: Kode Promo
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardTitle('Kode Promo'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoController,
                        enabled: !_isApplyingPromo && !_isSubmitting,
                        textCapitalization: TextCapitalization.characters,
                        onChanged: (value) {
                          // Kode diubah setelah promo terpasang: batalkan promo lama
                          if (_appliedPromoCode != null &&
                              value.trim().toUpperCase() !=
                                  _appliedPromoCode) {
                            _clearPromo(clearInput: false);
                          }
                        },
                        style: GoogleFonts.poppins(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Masukkan kode promo',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: Colors.grey,
                          ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0077CC),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: (_isApplyingPromo || _isSubmitting)
                            ? null
                            : _applyPromo,
                        child: _isApplyingPromo
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Terapkan',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
                if (_promoMessage != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _promoMessage!,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: _promoIsError
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF16A34A),
                          ),
                        ),
                      ),
                      if (_appliedPromoCode != null)
                        GestureDetector(
                          onTap: _isSubmitting ? null : _clearPromo,
                          child: Text(
                            'Hapus',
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
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Rincian Harga
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardTitle('Rincian Harga'),
                const SizedBox(height: 12),
                _priceRow(
                  'Paket ${widget.city.cityName}',
                  FormatHelper.rupiah(_hargaPaket),
                ),
                if (_tambahanUnit > 0)
                  _priceRow(
                    'Tambahan unit ${widget.unit.name}',
                    FormatHelper.rupiah(_tambahanUnit),
                  ),
                if (_discountAmount > 0)
                  _priceRow(
                    'Diskon ($_appliedPromoCode)',
                    '- ${FormatHelper.rupiah(_discountAmount)}',
                    valueColor: const Color(0xFF16A34A),
                  ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(),
                ),
                _priceRow(
                  'Total',
                  FormatHelper.rupiah(_totalBayar),
                  isBold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. Syarat & Ketentuan Privat Trip
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.redAccent),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.info,
                      size: 16,
                      color: Color(0xFF0077CC),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Syarat dan Ketentuan Privat Trip',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _syaratText,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          CheckboxListTile(
            title: Text(
              'Saya telah membaca dan menyetujui syarat & Ketentuan yang berlaku',
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.black87),
            ),
            value: _isAgreed,
            onChanged: (val) => setState(() {
              _isAgreed = val ?? false;
              if (_isAgreed) _showSubmitError = false;
            }),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            activeColor: const Color(0xFFFF8A3D),
          ),
          const SizedBox(height: 12),

          // 6. Banner error & tombol lanjut
          if (_showSubmitError) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFDE8E8),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFF87171), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.info,
                    color: Color(0xFFDC2626),
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Data pemesanan belum lengkap',
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Centang persetujuan syarat & ketentuan terlebih dahulu.',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFFDC2626),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isAgreed
                    ? const Color(0xFFFF8A3D)
                    : const Color(0xFFD1D5DB),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: _isSubmitting ? null : _handleLanjut,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Lanjut Ke Pembayaran',
                          style: GoogleFonts.poppins(
                            color: _isAgreed
                                ? Colors.white
                                : const Color(0xFF4A5568),
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          LucideIcons.arrowRight,
                          size: 20,
                          color: _isAgreed
                              ? Colors.white
                              : const Color(0xFF4A5568),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );

  Widget _cardTitle(String text) => Text(
        text,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.bold,
          fontSize: 12,
          color: Colors.grey,
        ),
      );

  Widget _cityCol(String top, String code, String bottom) => Column(
        children: [
          Text(
            top,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Text(
            code,
            style: GoogleFonts.poppins(
              color: const Color(0xFF0077CC),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Text(
            bottom,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: const Color(0xFF4A5568),
            ),
          ),
        ],
      );

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _priceRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: isBold ? 13.5 : 12.5,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                  color: Colors.black87,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: isBold ? 13.5 : 12.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ],
        ),
      );
}
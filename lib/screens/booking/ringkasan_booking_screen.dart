import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/schedule_model.dart';

typedef HeaderMap = Map<String, String>;

class RingkasanBookingScreen extends StatefulWidget {
  final ScheduleModel? schedule;
  final String? titikKeberangkatan;
  final String? titikKedatangan;
  final List<int> selectedSeats;
  final int hargaPerKursi;
  final String? authToken;

  const RingkasanBookingScreen({
    super.key,
    this.schedule,
    this.titikKeberangkatan,
    this.titikKedatangan,
    required this.selectedSeats,
    required this.hargaPerKursi,
    this.authToken,
  });

  @override
  State<RingkasanBookingScreen> createState() => _RingkasanBookingScreenState();
}

class _RingkasanBookingScreenState extends State<RingkasanBookingScreen> {
  static const String _baseUrl = 'http://localhost:5001/api';

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hpController = TextEditingController();
  final TextEditingController _promoController = TextEditingController();

  bool _agreedTerms = false;
  bool _isApplyingPromo = false;
  String? _appliedPromoCode;
  int _discountAmount = 0;
  String? _promoMessage;
  bool _promoIsError = false;

  int get _seatCount =>
      widget.selectedSeats.isNotEmpty ? widget.selectedSeats.length : 1;

  int get _subtotalTiket => _seatCount * widget.hargaPerKursi;

  int get _totalPembayaran {
    final total = _subtotalTiket - _discountAmount;
    return total < 0 ? 0 : total;
  }

  @override
  void initState() {
    super.initState();
    _prefillUserIfAvailable();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hpController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _prefillUserIfAvailable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString('user_name') ??
          prefs.getString('full_name') ??
          prefs.getString('name') ??
          '';
      final savedPhone = prefs.getString('user_phone') ??
          prefs.getString('phone') ??
          prefs.getString('no_hp') ??
          '';
      if (!mounted) return;
      if (_namaController.text.trim().isEmpty && savedName.trim().isNotEmpty) {
        _namaController.text = savedName.trim();
      }
      if (_hpController.text.trim().isEmpty && savedPhone.trim().isNotEmpty) {
        _hpController.text = savedPhone.trim();
      }
    } catch (_) {}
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

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  int _computeDiscountFromPromoMap(Map<dynamic, dynamic> promo, int subtotal) {
    final directDiscount = promo['discount_amount'] ??
        promo['discountAmount'] ??
        promo['potongan'] ??
        promo['nominal_diskon'];
    if (directDiscount != null) {
      final parsed = num.tryParse(directDiscount.toString().replaceAll(RegExp(r'[^\d.-]'), ''));
      if (parsed != null && parsed > 0) {
        return parsed.round().clamp(0, subtotal);
      }
    }

    final rawType = (promo['discount_type'] ??
            promo['discountType'] ??
            promo['type'] ??
            promo['tipe'] ??
            '')
        .toString()
        .trim()
        .toLowerCase();

    final rawVal = promo['discount_value'] ??
        promo['discountValue'] ??
        promo['value'] ??
        promo['nilai'] ??
        promo['discount'] ??
        0;
    final val = num.tryParse(rawVal.toString().replaceAll(RegExp(r'[^\d.-]'), '')) ?? 0;
    if (val <= 0) return 0;

    final isPercent = rawType.contains('percent') ||
        rawType.contains('persen') ||
        rawType == '%' ||
        (rawType.isEmpty && val <= 100);

    int calculated = isPercent ? (subtotal * (val / 100)).round() : val.round();

    final maxDiscRaw = promo['max_discount'] ?? promo['maxDiscount'] ?? promo['maks_diskon'];
    if (maxDiscRaw != null) {
      final maxDisc = num.tryParse(maxDiscRaw.toString().replaceAll(RegExp(r'[^\d.-]'), ''));
      if (maxDisc != null && maxDisc > 0 && calculated > maxDisc.round()) {
        calculated = maxDisc.round();
      }
    }

    return calculated.clamp(0, subtotal);
  }

  void _clearAppliedPromo({bool keepInput = false}) {
    setState(() {
      _appliedPromoCode = null;
      _discountAmount = 0;
      _promoMessage = null;
      _promoIsError = false;
      if (!keepInput) {
        _promoController.clear();
      }
    });
  }

  Future<void> _applyPromoCode() async {
    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty) {
      _clearAppliedPromo();
      setState(() {
        _promoMessage = 'Masukkan kode promo terlebih dahulu.';
        _promoIsError = true;
      });
      return;
    }

    setState(() {
      _isApplyingPromo = true;
      _promoMessage = null;
      _promoIsError = false;
    });

    final headers = await _headers();
    int? resolvedDiscount;
    String resolvedCode = code;
    String? errorText;

    // 1. Coba endpoint validasi promo di backend
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/promos/validate'),
            headers: headers,
            body: jsonEncode({
              'code': code,
              'promo_code': code,
              'subtotal': _subtotalTiket,
              'total_amount': _subtotalTiket,
              'schedule_id': widget.schedule?.id,
              'seat_count': _seatCount,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (res.body.trim().isNotEmpty) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          final successFlag = decoded['success'] != false && res.statusCode >= 200 && res.statusCode < 300;
          if (!successFlag) {
            errorText = (decoded['message'] ?? 'Kode promo tidak valid atau tidak berlaku.').toString();
          } else {
            final dataMap = decoded['data'] is Map
                ? Map<dynamic, dynamic>.from(decoded['data'] as Map)
                : Map<dynamic, dynamic>.from(decoded);
            final promoObj = dataMap['promo'] is Map
                ? Map<dynamic, dynamic>.from(dataMap['promo'] as Map)
                : dataMap;
            resolvedCode = (promoObj['code'] ?? promoObj['promo_code'] ?? code)
                .toString()
                .trim()
                .toUpperCase();
            resolvedDiscount = _computeDiscountFromPromoMap(promoObj, _subtotalTiket);
          }
        }
      }
    } catch (_) {}

    // 2. Fallback ke GET /promos bila endpoint /promos/validate belum tersedia
    if (resolvedDiscount == null && errorText == null) {
      try {
        final listRes = await http
            .get(Uri.parse('$_baseUrl/promos'), headers: headers)
            .timeout(const Duration(seconds: 6));

        if (listRes.statusCode >= 200 && listRes.statusCode < 300) {
          final decoded = jsonDecode(listRes.body);
          final rawList = decoded is List
              ? decoded
              : (decoded is Map && decoded['data'] is List
                  ? decoded['data'] as List
                  : (decoded is Map && decoded['data'] is Map && (decoded['data'] as Map)['promos'] is List
                      ? (decoded['data'] as Map)['promos'] as List
                      : <dynamic>[]));

          Map<dynamic, dynamic>? matchedPromo;
          for (final item in rawList) {
            if (item is Map) {
              final itemCode = (item['code'] ?? item['promo_code'] ?? item['kode'] ?? '')
                  .toString()
                  .trim()
                  .toUpperCase();
              if (itemCode == code) {
                matchedPromo = item;
                break;
              }
            }
          }

          if (matchedPromo == null) {
            errorText = 'Kode promo "$code" tidak ditemukan.';
          } else {
            final status = (matchedPromo['status'] ?? '').toString().trim().toLowerCase();
            if (status.isNotEmpty &&
                !['active', 'aktif', 'enabled', 'valid'].contains(status)) {
              errorText = 'Kode promo "$code" sedang tidak aktif.';
            }

            final quotaRaw = matchedPromo['quota'] ?? matchedPromo['usage_limit'] ?? matchedPromo['kuota'];
            final usedRaw = matchedPromo['used_count'] ?? matchedPromo['used'] ?? matchedPromo['terpakai'] ?? 0;
            if (errorText == null && quotaRaw != null) {
              final q = int.tryParse(quotaRaw.toString());
              final u = int.tryParse(usedRaw.toString()) ?? 0;
              if (q != null && q > 0 && u >= q) {
                errorText = 'Kuota kode promo "$code" sudah habis.';
              }
            }

            final expRaw = (matchedPromo['expired_at'] ??
                    matchedPromo['end_date'] ??
                    matchedPromo['valid_until'] ??
                    '')
                .toString()
                .trim();
            if (errorText == null && expRaw.isNotEmpty) {
              final expDate = DateTime.tryParse(expRaw.replaceFirst(' ', 'T'));
              if (expDate != null && DateTime.now().isAfter(expDate)) {
                errorText = 'Kode promo "$code" sudah kedaluwarsa.';
              }
            }

            final minRaw = matchedPromo['min_purchase'] ??
                matchedPromo['min_order'] ??
                matchedPromo['minimum_transaction'] ??
                matchedPromo['minimal_transaksi'];
            if (errorText == null && minRaw != null) {
              final minPurchase = num.tryParse(minRaw.toString().replaceAll(RegExp(r'[^\d.-]'), ''));
              if (minPurchase != null && minPurchase > 0 && _subtotalTiket < minPurchase.round()) {
                errorText = 'Minimal transaksi untuk promo ini ${_formatRupiah(minPurchase.round())}.';
              }
            }

            if (errorText == null) {
              resolvedCode = (matchedPromo['code'] ?? matchedPromo['promo_code'] ?? code)
                  .toString()
                  .trim()
                  .toUpperCase();
              resolvedDiscount = _computeDiscountFromPromoMap(matchedPromo, _subtotalTiket);
            }
          }
        } else {
          errorText = 'Gagal memverifikasi kode promo ke server.';
        }
      } catch (_) {
        errorText = 'Tidak dapat terhubung ke server promo.';
      }
    }

    if (!mounted) return;
    setState(() {
      _isApplyingPromo = false;
      if (errorText != null || resolvedDiscount == null) {
        _appliedPromoCode = null;
        _discountAmount = 0;
        _promoMessage = errorText ?? 'Kode promo tidak valid.';
        _promoIsError = true;
      } else {
        _appliedPromoCode = resolvedCode;
        _discountAmount = resolvedDiscount;
        _promoMessage = resolvedDiscount > 0
            ? 'Promo $resolvedCode diterapkan (${_formatRupiah(resolvedDiscount)})'
            : 'Promo $resolvedCode diterapkan';
        _promoIsError = false;
      }
    });
  }

  Future<void> _handleProceedToPayment() async {
    final nama = _namaController.text.trim();
    final hp = _hpController.text.trim();

    if (nama.isEmpty || hp.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lengkapi Nama Lengkap dan Nomor HP terlebih dahulu.',
            style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white),
          ),
          backgroundColor: const Color(0xFFE53E3E),
        ),
      );
      return;
    }

    if (!_agreedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Centang persetujuan Syarat & Ketentuan terlebih dahulu.',
            style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white),
          ),
          backgroundColor: const Color(0xFFE53E3E),
        ),
      );
      return;
    }

    final payload = <String, dynamic>{
      'schedule_id': widget.schedule?.id,
      'passenger_name': nama,
      'passenger_phone': hp,
      'seats': widget.selectedSeats,
      'seat_numbers': widget.selectedSeats,
      'pickup_location': widget.titikKeberangkatan ?? '',
      'dropoff_location': widget.titikKedatangan ?? '',
      'subtotal': _subtotalTiket,
      'discount_amount': _discountAmount,
      'total_price': _totalPembayaran,
      'promo_code': _appliedPromoCode,
    };

    try {
      final headers = await _headers();
      final res = await http
          .post(
            Uri.parse('$_baseUrl/bookings'),
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _appliedPromoCode != null
                  ? 'Booking dibuat dengan promo $_appliedPromoCode (${_formatRupiah(_totalPembayaran)}).'
                  : 'Booking dibuat (${_formatRupiah(_totalPembayaran)}).',
              style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white),
            ),
            backgroundColor: const Color(0xFF0A66C2),
          ),
        );
      } else {
        String msg = 'Gagal memproses booking (HTTP ${res.statusCode}).';
        try {
          final bodyJson = jsonDecode(res.body);
          if (bodyJson is Map && bodyJson['message'] != null) {
            msg = bodyJson['message'].toString();
          }
        } catch (_) {}
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg, style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white)),
            backgroundColor: const Color(0xFFE53E3E),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tidak dapat terhubung ke server booking.',
            style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.white),
          ),
          backgroundColor: const Color(0xFFE53E3E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canSubmit = _agreedTerms &&
        _namaController.text.trim().isNotEmpty &&
        _hpController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Ringkasan Booking',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 17,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Kartu Data Penumpang + Kode Promo
            Container(
              padding: const EdgeInsets.all(16),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Data Penumpang',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Nama Lengkap',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _namaController,
                    onChanged: (_) => setState(() {}),
                    style: GoogleFonts.poppins(fontSize: 12.5, color: const Color(0xFF1E293B)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Nomor HP',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _hpController,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => setState(() {}),
                    style: GoogleFonts.poppins(fontSize: 12.5, color: const Color(0xFF1E293B)),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Masukkan Kode Promo',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 148,
                        child: TextField(
                          controller: _promoController,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (val) {
                            if (_appliedPromoCode != null &&
                                val.trim().toUpperCase() != _appliedPromoCode) {
                              _clearAppliedPromo(keepInput: true);
                            }
                          },
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0A66C2),
                          ),
                          decoration: InputDecoration(
                            hintText: 'Cth : MARLIBU...',
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey.shade400,
                            ),
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF1F5F9),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: _appliedPromoCode != null
                                ? GestureDetector(
                                    onTap: () => _clearAppliedPromo(),
                                    child: const Icon(LucideIcons.x, size: 15, color: Color(0xFF64748B)),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        height: 34,
                        child: ElevatedButton(
                          onPressed: _isApplyingPromo ? null : _applyPromoCode,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0A66C2),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isApplyingPromo
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _appliedPromoCode != null ? 'Ubah' : 'Pakai',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (_promoMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _promoMessage!,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: _promoIsError
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF059669),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Kartu Rincian Harga
            Container(
              padding: const EdgeInsets.all(16),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Rincian Harga',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tiket ($_seatCount Kursi)',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF475569),
                        ),
                      ),
                      Text(
                        _formatRupiah(_subtotalTiket),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                  if (_discountAmount > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _appliedPromoCode != null
                              ? 'Diskon Promo ($_appliedPromoCode)'
                              : 'Diskon Promo',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF059669),
                          ),
                        ),
                        Text(
                          '- ${_formatRupiah(_discountAmount)}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Divider(height: 22, color: Color(0xFFE2E8F0)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total',
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      Text(
                        _formatRupiah(_totalPembayaran),
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Syarat dan Ketentuan
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.info, size: 15, color: Color(0xFFEF4444)),
                      const SizedBox(width: 6),
                      Text(
                        'Syarat dan Ketentuan',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Pengembalian dana 75% dari total pesanan\n'
                    '• Pastikan hadir 1 jam sebelum keberangkatan\n'
                    '• Dilarang bawa hewan/barang berbau yang mengganggu kenyamanan\n'
                    '• Tarif penuh untuk anak usia 3 tahun ke atas\n'
                    '• Konfirmasi titik jemput serta tujuan',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      height: 1.45,
                      color: const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Checkbox(
                  value: _agreedTerms,
                  activeColor: const Color(0xFF0A66C2),
                  onChanged: (v) => setState(() => _agreedTerms = v ?? false),
                ),
                Expanded(
                  child: Text(
                    'Saya telah membaca dan menyetujui syarat & Ketentuan yang berlaku',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: canSubmit ? _handleProceedToPayment : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8A3D),
                  disabledBackgroundColor: const Color(0xFFCBD5E1),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lanjut Ke Pembayaran',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(LucideIcons.arrowRight, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
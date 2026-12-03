import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/schedule_model.dart';
import '../payment/pilih_metode_bayar_screen.dart';

typedef HeaderMap = Map<String, String>;

class RingkasanBookingScreen extends StatefulWidget {
  final ScheduleModel? schedule;
  final String? titikKeberangkatan;
  final String? titikKedatangan;
  final List<int> selectedSeats;
  final int hargaPerKursi;
  final String? authToken;
  final Widget Function(Map<String, dynamic> bookingResponse)? paymentPageBuilder;

  const RingkasanBookingScreen({
    super.key,
    this.schedule,
    this.titikKeberangkatan,
    this.titikKedatangan,
    required this.selectedSeats,
    required this.hargaPerKursi,
    this.authToken,
    this.paymentPageBuilder,
  });

  @override
  State<RingkasanBookingScreen> createState() => _RingkasanBookingScreenState();
}

class _RingkasanBookingScreenState extends State<RingkasanBookingScreen> {
  static const String _baseUrl = 'http://localhost:5001/api';
  static const Color _orange = Color(0xFFFF8A3D);
  static const Color _blue = Color(0xFF0A66C2);

  static const String _msgPromoKosong = 'Ketik dulu kode promonya ya.';
  static const String _msgPromoTidakAda = 'Kode promo ini belum tersedia.';
  static const String _msgPromoNonaktif = 'Kode promo ini sedang tidak aktif.';
  static const String _msgPromoHabis = 'Kuota promo ini sudah penuh.';
  static const String _msgPromoExpired = 'Masa berlaku promo ini sudah lewat.';
  static const String _msgPromoGagalCek = 'Layanan promo belum bisa diakses sekarang.';
  static const String _msgPromoOffline = 'Koneksi ke server promo sedang terputus.';

  static const String _msgFormKurangSemua =
      'Isi nama lengkap, nomor HP, lalu centang persetujuan dulu.';
  static const String _msgNamaKosong = 'Nama lengkap penumpang belum diisi.';
  static const String _msgHpKosong = 'Nomor HP penumpang belum diisi.';
  // DIUBAH: pesan validasi nomor HP dipecah jadi tiga
  static const String _msgHpBukanAngka = 'Nomor HP hanya boleh berisi angka.';
  static const String _msgHpTerlaluPanjang = 'Nomor HP maksimal 13 digit.';
  static const String _msgHpTerlaluPendek = 'Nomor HP minimal 10 digit.';
  static const String _msgSnkBelumCentang =
      'Centang dulu persetujuan syarat & ketentuan.';
  static const String _msgBookingGagal =
      'Pesanan belum berhasil diproses. Coba beberapa saat lagi.';
  static const String _msgBookingOffline =
      'Koneksi ke server terganggu, pesanan belum terkirim.';
  static const String _msgSesiHabis =
      'Sesi login kamu berakhir. Silakan login ulang.';
  static const String _msgKursiPenuh =
      'Kursi yang kamu pilih sudah dipesan orang lain. Pilih kursi lain ya.';
  static const String _msgDataTidakLengkap =
      'Data pemesanan belum lengkap. Periksa kembali isian kamu.';
  static const String _msgDataPembayaranKosong =
      'Pesanan terbuat, tetapi data pembayaran belum lengkap. Coba lagi.';

  final _namaController = TextEditingController();
  final _hpController = TextEditingController();
  final _promoController = TextEditingController();

  bool _agreedTerms = false;
  bool _isApplyingPromo = false;
  bool _isSubmittingBooking = false;
  String? _appliedPromoCode;
  int _discountAmount = 0;
  String? _promoMessage;
  bool _promoIsError = false;
  String? _formErrorMessage;

  int get _seatCount =>
      widget.selectedSeats.isNotEmpty ? widget.selectedSeats.length : 1;
  int get _subtotalTiket => _seatCount * widget.hargaPerKursi;
  int get _totalPembayaran =>
      (_subtotalTiket - _discountAmount).clamp(0, _subtotalTiket);

  // DIUBAH: error yang tampil langsung saat mengetik hanya jika
  // ada karakter bukan angka atau panjangnya melebihi 13 digit.
  String? get _phoneError {
    final hp = _hpController.text.trim();
    if (hp.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(hp)) return _msgHpBukanAngka;
    if (hp.length > 13) return _msgHpTerlaluPanjang;
    return null;
  }

  // BARU: nomor terlalu pendek hanya dicek saat tombol ditekan
  bool get _isPhoneTooShort {
    final hp = _hpController.text.trim();
    return hp.isNotEmpty && hp.length < 10;
  }

  bool get _isFormReady =>
      _namaController.text.trim().isNotEmpty &&
      _hpController.text.trim().isNotEmpty &&
      _phoneError == null &&
      !_isPhoneTooShort &&
      _agreedTerms;

  String _nonEmpty(String? v, String fallback) {
    final t = (v ?? '').trim();
    return t.isNotEmpty ? t : fallback;
  }

  String get _originCity => _nonEmpty(widget.schedule?.origin, 'Keberangkatan');
  String get _destinationCity =>
      _nonEmpty(widget.schedule?.destination, 'Tujuan');
  String get _departureTime => _nonEmpty(widget.schedule?.departureTime, '-');
  String get _arrivalTime => _nonEmpty(widget.schedule?.arrivalTime, '-');
  String get _durationLabel => _nonEmpty(widget.schedule?.durationText, '-');
  String get _dateLabel => _nonEmpty(widget.schedule?.departureDate, '-');
  String get _vehicleName => _nonEmpty(widget.schedule?.vehicleName, 'Armada');
  String get _plateNumber => _nonEmpty(widget.schedule?.plateNumber, '-');

  String get _seatsLabel {
    if (widget.selectedSeats.isEmpty) return '-';
    final sorted = [...widget.selectedSeats]..sort();
    return sorted.join(', ');
  }

  String _cityCode(String city) {
    final clean = city.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    return clean.length >= 3
        ? clean.substring(0, 3)
        : (clean.isNotEmpty ? clean : 'RUT');
  }

  TextStyle _txt(
    double size, {
    FontWeight weight = FontWeight.normal,
    Color color = const Color(0xFF1E293B),
    double? height,
  }) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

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

  void _syncFormErrorIfComplete() {
    if (_formErrorMessage != null && _isFormReady) _formErrorMessage = null;
  }

  String? _firstPref(SharedPreferences prefs, List<String> keys) {
    for (final k in keys) {
      final v = prefs.getString(k)?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  Future<void> _prefillUserIfAvailable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = _firstPref(prefs, ['user_name', 'full_name', 'name']);
      final phone = _firstPref(prefs, ['user_phone', 'phone', 'no_hp']);
      if (!mounted) return;
      if (_namaController.text.trim().isEmpty && name != null) {
        _namaController.text = name;
      }
      if (_hpController.text.trim().isEmpty && phone != null) {
        _hpController.text = phone;
      }
      setState(_syncFormErrorIfComplete);
    } catch (_) {}
  }

  Future<String> _resolveToken() async {
    final direct = (widget.authToken ?? '').trim();
    if (direct.isNotEmpty) {
      return direct.replaceFirst(
          RegExp(r'^Bearer\s+', caseSensitive: false), '');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return _firstPref(prefs, [
            'token',
            'auth_token',
            'access_token',
            'jwt_token',
            'user_token'
          ])?.replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '') ??
          '';
    } catch (_) {
      return '';
    }
  }

  Future<HeaderMap> _headers() async {
    final headers = HeaderMap.from({
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    });
    final token = await _resolveToken();
    if (token.isNotEmpty) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return 'Rp $buf';
  }

  num? _parseNum(dynamic raw) => raw == null
      ? null
      : num.tryParse(raw.toString().replaceAll(RegExp(r'[^\d.-]'), ''));

  dynamic _firstVal(Map<dynamic, dynamic> map, List<String> keys) {
    for (final k in keys) {
      if (map.containsKey(k) && map[k] != null) return map[k];
    }
    return null;
  }

  int _computeDiscountFromPromoMap(Map<dynamic, dynamic> promo, int subtotal) {
    final direct = _parseNum(_firstVal(promo,
        ['discount_amount', 'discountAmount', 'potongan', 'nominal_diskon']));
    if (direct != null && direct > 0) return direct.round().clamp(0, subtotal);

    final rawType = (_firstVal(
                promo, ['discount_type', 'discountType', 'type', 'tipe']) ??
            '')
        .toString()
        .trim()
        .toLowerCase();
    final val = _parseNum(_firstVal(promo, [
          'discount_value',
          'discountValue',
          'value',
          'nilai',
          'discount'
        ])) ??
        0;
    if (val <= 0) return 0;

    final isPercent = rawType.contains('percent') ||
        rawType.contains('persen') ||
        rawType == '%' ||
        (rawType.isEmpty && val <= 100);
    int calc = isPercent ? (subtotal * (val / 100)).round() : val.round();

    final maxDisc = _parseNum(
        _firstVal(promo, ['max_discount', 'maxDiscount', 'maks_diskon']));
    if (maxDisc != null && maxDisc > 0 && calc > maxDisc.round()) {
      calc = maxDisc.round();
    }
    return calc.clamp(0, subtotal);
  }

  void _clearAppliedPromo({bool keepInput = false}) {
    setState(() {
      _appliedPromoCode = null;
      _discountAmount = 0;
      _promoMessage = null;
      _promoIsError = false;
      if (!keepInput) _promoController.clear();
    });
  }

  void _setPromoResult({
    String? code,
    int discount = 0,
    String? message,
    bool isError = false,
  }) =>
      setState(() {
        _isApplyingPromo = false;
        _appliedPromoCode = isError ? null : code;
        _discountAmount = isError ? 0 : discount;
        _promoMessage = message;
        _promoIsError = isError;
      });

  Future<void> _applyPromoCode() async {
    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty) {
      _clearAppliedPromo();
      setState(() {
        _promoMessage = _msgPromoKosong;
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
          final ok = decoded['success'] != false &&
              res.statusCode >= 200 &&
              res.statusCode < 300;
          if (!ok) {
            errorText = _msgPromoTidakAda;
          } else {
            final dataMap = decoded['data'] is Map
                ? Map<dynamic, dynamic>.from(decoded['data'] as Map)
                : Map<dynamic, dynamic>.from(decoded);
            final promoObj = dataMap['promo'] is Map
                ? Map<dynamic, dynamic>.from(dataMap['promo'] as Map)
                : dataMap;
            resolvedCode = (_firstVal(promoObj, ['code', 'promo_code']) ?? code)
                .toString()
                .trim()
                .toUpperCase();
            resolvedDiscount =
                _computeDiscountFromPromoMap(promoObj, _subtotalTiket);
          }
        }
      }
    } catch (_) {}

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
                  : (decoded is Map &&
                          decoded['data'] is Map &&
                          (decoded['data'] as Map)['promos'] is List
                      ? (decoded['data'] as Map)['promos'] as List
                      : const <dynamic>[]));

          Map<dynamic, dynamic>? matched;
          for (final item in rawList) {
            if (item is Map) {
              final itemCode =
                  (_firstVal(item, ['code', 'promo_code', 'kode']) ?? '')
                      .toString()
                      .trim()
                      .toUpperCase();
              if (itemCode == code) {
                matched = item;
                break;
              }
            }
          }

          if (matched == null) {
            errorText = _msgPromoTidakAda;
          } else {
            final status =
                (matched['status'] ?? '').toString().trim().toLowerCase();
            if (status.isNotEmpty &&
                !['active', 'aktif', 'enabled', 'valid'].contains(status)) {
              errorText = _msgPromoNonaktif;
            }

            final quotaRaw =
                _firstVal(matched, ['quota', 'usage_limit', 'kuota']);
            final usedRaw =
                _firstVal(matched, ['used_count', 'used', 'terpakai']) ?? 0;
            if (errorText == null && quotaRaw != null) {
              final q = int.tryParse(quotaRaw.toString());
              final u = int.tryParse(usedRaw.toString()) ?? 0;
              if (q != null && q > 0 && u >= q) {
                errorText = _msgPromoHabis;
              }
            }

            final expRaw = (_firstVal(
                        matched, ['expired_at', 'end_date', 'valid_until']) ??
                    '')
                .toString()
                .trim();
            if (errorText == null && expRaw.isNotEmpty) {
              final expDate = DateTime.tryParse(expRaw.replaceFirst(' ', 'T'));
              if (expDate != null && DateTime.now().isAfter(expDate)) {
                errorText = _msgPromoExpired;
              }
            }

            final minPurchase = _parseNum(_firstVal(matched, [
              'min_purchase',
              'min_order',
              'minimum_transaction',
              'minimal_transaksi',
            ]));
            if (errorText == null &&
                minPurchase != null &&
                minPurchase > 0 &&
                _subtotalTiket < minPurchase.round()) {
              errorText =
                  'Minimal belanja ${_formatRupiah(minPurchase.round())} untuk pakai promo ini.';
            }

            if (errorText == null) {
              resolvedCode = (_firstVal(matched, ['code', 'promo_code']) ?? code)
                  .toString()
                  .trim()
                  .toUpperCase();
              resolvedDiscount =
                  _computeDiscountFromPromoMap(matched, _subtotalTiket);
            }
          }
        } else {
          errorText = _msgPromoGagalCek;
        }
      } catch (_) {
        errorText = _msgPromoOffline;
      }
    }

    if (!mounted) return;
    if (errorText != null || resolvedDiscount == null) {
      _setPromoResult(message: errorText ?? _msgPromoTidakAda, isError: true);
    } else {
      _setPromoResult(
        code: resolvedCode,
        discount: resolvedDiscount,
        message: resolvedDiscount > 0
            ? 'Potongan $resolvedCode sebesar ${_formatRupiah(resolvedDiscount)} aktif.'
            : 'Kode $resolvedCode aktif.',
      );
    }
  }

  void _showSnack(String msg, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: _txt(12.5, color: Colors.white)),
      backgroundColor: isError ? const Color(0xFFE53E3E) : _blue,
    ));
  }

  /// Pesan error milik aplikasi sendiri (bukan teks dari server).
  String _bookingErrorMessage(int statusCode) {
    switch (statusCode) {
      case 401:
      case 403:
        return _msgSesiHabis;
      case 409:
        return _msgKursiPenuh;
      case 400:
      case 422:
        return _msgDataTidakLengkap;
      default:
        return _msgBookingGagal;
    }
  }

  Future<void> _handleProceedToPayment() async {
    if (_isSubmittingBooking) return;

    final nama = _namaController.text.trim();
    final hp = _hpController.text.trim();

    String? err;
    if (nama.isEmpty && hp.isEmpty) {
      err = _msgFormKurangSemua;
    } else if (nama.isEmpty) {
      err = _msgNamaKosong;
    } else if (hp.isEmpty) {
      err = _msgHpKosong;
    } else if (_phoneError != null) {
      err = _phoneError;
    } else if (_isPhoneTooShort) {
      // DIUBAH: nomor terlalu pendek baru ditolak saat tombol ditekan
      err = _msgHpTerlaluPendek;
    } else if (!_agreedTerms) {
      err = _msgSnkBelumCentang;
    }
    if (err != null) {
      setState(() => _formErrorMessage = err);
      return;
    }

    setState(() {
      _formErrorMessage = null;
      _isSubmittingBooking = true;
    });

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
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (res.statusCode >= 200 && res.statusCode < 300) {
        Map<String, dynamic> bookingData = {'total_price': _totalPembayaran};
        try {
          final decoded = jsonDecode(res.body);
          if (decoded is Map<String, dynamic>) {
            bookingData = decoded['data'] is Map<String, dynamic>
                ? Map<String, dynamic>.from(decoded['data'])
                : Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}

        final bookingId =
            _parseNum(bookingData['id'] ?? bookingData['booking_id'])?.toInt();
        final paymentId = _parseNum(bookingData['payment_id'])?.toInt();
        final kodeBooking = bookingData['booking_code']?.toString();
        final amount =
            _parseNum(bookingData['total_amount'] ?? bookingData['total_price'])
                    ?.toDouble() ??
                _totalPembayaran.toDouble();

        // Tanpa ID booking, layar upload bukti tidak bisa bekerja.
        if (widget.paymentPageBuilder == null && bookingId == null) {
          setState(() {
            _isSubmittingBooking = false;
            _formErrorMessage = _msgDataPembayaranKosong;
          });
          return;
        }

        final token = await _resolveToken();
        if (!mounted) return;
        setState(() => _isSubmittingBooking = false);

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => widget.paymentPageBuilder != null
                ? widget.paymentPageBuilder!(bookingData)
                : PilihMetodeBayarScreen(
                    totalBayar: _formatRupiah(_totalPembayaran),
                    bookingId: bookingId,
                    paymentId: paymentId,
                    amount: amount,
                    kodeBooking: kodeBooking,
                    authToken: token.isNotEmpty ? token : null,
                  ),
          ),
        );
        return;
      }

      // Gagal: tampilkan pesan buatan sendiri, detail server hanya di log.
      debugPrint('POST /bookings ${res.statusCode}: ${res.body}');
      final pesan = _bookingErrorMessage(res.statusCode);
      setState(() {
        _isSubmittingBooking = false;
        _formErrorMessage = pesan;
      });
      _showSnack(pesan);
    } catch (e) {
      debugPrint('Booking error: $e');
      if (!mounted) return;
      setState(() {
        _isSubmittingBooking = false;
        _formErrorMessage = _msgBookingOffline;
      });
      _showSnack(_msgBookingOffline);
    }
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );

  Widget _cardTitle(String text) =>
      Text(text, style: _txt(13.5, weight: FontWeight.bold));

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style:
              _txt(11.5, weight: FontWeight.w500, color: const Color(0xFF475569)),
        ),
      );

  // Input dengan garis merah + pesan error di bawah kolom (jika errorText ada)
  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    String? errorText,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            onChanged: (_) => setState(_syncFormErrorIfComplete),
            style: _txt(12.5),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: _txt(11.5, color: const Color(0xFF94A3B8)),
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: errorText != null
                    ? const BorderSide(color: Color(0xFFDC2626), width: 1.2)
                    : BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: errorText != null
                    ? const BorderSide(color: Color(0xFFDC2626), width: 1.2)
                    : BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: errorText != null
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF0A66C2),
                  width: 1.2,
                ),
              ),
            ),
          ),
          if (errorText != null) ...[
            const SizedBox(height: 6),
            Text(
              errorText,
              style: _txt(11,
                  weight: FontWeight.w500, color: const Color(0xFFDC2626)),
            ),
          ],
        ],
      );

  Widget _routeDot() => Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(color: _blue, shape: BoxShape.circle),
      );

  Widget _routeLine() => const Expanded(
        child: Divider(color: _blue, thickness: 1.5, height: 1),
      );

  Widget _buildRouteEndpoint({
    required String time,
    required String code,
    required String city,
    required CrossAxisAlignment align,
    TextAlign? textAlign,
  }) =>
      SizedBox(
        width: 76,
        child: Column(
          crossAxisAlignment: align,
          children: [
            Text(time, style: _txt(12.5, weight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(code, style: _txt(12, weight: FontWeight.w700, color: _blue)),
            Text(
              city,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: textAlign,
              style: _txt(11, color: const Color(0xFF64748B)),
            ),
          ],
        ),
      );

  Widget _buildRouteCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle('Rute Perjalanan'),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildRouteEndpoint(
                  time: _departureTime,
                  code: _cityCode(_originCity),
                  city: _originCity,
                  align: CrossAxisAlignment.start,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(_durationLabel,
                          style: _txt(10.5, color: const Color(0xFF64748B))),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _routeDot(),
                          _routeLine(),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(LucideIcons.car, size: 16, color: _blue),
                          ),
                          _routeLine(),
                          _routeDot(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _dateLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(10.5, color: const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                _buildRouteEndpoint(
                  time: _arrivalTime,
                  code: _cityCode(_destinationCity),
                  city: _destinationCity,
                  align: CrossAxisAlignment.end,
                  textAlign: TextAlign.end,
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildVehicleSeatCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle('Kendaraan & Kursi'),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _vehicleName,
                        style: _txt(12.5,
                            weight: FontWeight.w600,
                            color: const Color(0xFF334155)),
                      ),
                      const SizedBox(height: 2),
                      Text(_plateNumber,
                          style: _txt(11.5, color: const Color(0xFF64748B))),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Kursi',
                        style: _txt(11.5, color: const Color(0xFF64748B))),
                    const SizedBox(height: 2),
                    Text(_seatsLabel,
                        style: _txt(12.5, weight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

  Widget _buildPromoRow() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Masukkan Kode Promo',
                style: _txt(12,
                    weight: FontWeight.w600, color: const Color(0xFF334155)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _promoController,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (val) {
                    if (_appliedPromoCode != null &&
                        val.trim().toUpperCase() != _appliedPromoCode) {
                      _clearAppliedPromo(keepInput: true);
                    }
                  },
                  style: _txt(11.5, weight: FontWeight.w600, color: _blue),
                  decoration: InputDecoration(
                    hintText: 'Cth : MARLIBU...',
                    hintStyle: _txt(11, color: Colors.grey.shade400),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: _appliedPromoCode != null
                        ? GestureDetector(
                            onTap: _clearAppliedPromo,
                            child: const Icon(LucideIcons.x,
                                size: 15, color: Color(0xFF64748B)),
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
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isApplyingPromo
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          _appliedPromoCode != null ? 'Ubah' : 'Pakai',
                          style: _txt(11,
                              weight: FontWeight.w600, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
          if (_promoMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              _promoMessage!,
              style: _txt(
                11,
                weight: FontWeight.w500,
                color: _promoIsError
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF059669),
              ),
            ),
          ],
        ],
      );

  Widget _priceRow(
    String label,
    String value, {
    double labelSize = 12,
    double valueSize = 12,
    FontWeight labelWeight = FontWeight.normal,
    FontWeight valueWeight = FontWeight.w600,
    Color labelColor = const Color(0xFF475569),
    Color valueColor = const Color(0xFF1E293B),
  }) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: _txt(labelSize, weight: labelWeight, color: labelColor)),
          Text(value,
              style: _txt(valueSize, weight: valueWeight, color: valueColor)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final ready = _isFormReady;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft,
              color: Colors.black, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Ringkasan Booking',
            style: _txt(17, weight: FontWeight.bold, color: Colors.black)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildRouteCard(),
            const SizedBox(height: 14),
            _buildVehicleSeatCard(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle('Data Penumpang'),
                  const SizedBox(height: 12),
                  _fieldLabel('Nama Lengkap'),
                  _buildInputField(
                      controller: _namaController,
                      hintText: 'Masukkan nama lengkap'),
                  const SizedBox(height: 12),
                  _fieldLabel('Nomor HP'),
                  _buildInputField(
                    controller: _hpController,
                    hintText: 'Masukkan nomor HP',
                    keyboardType: TextInputType.phone,
                    errorText: _phoneError,
                  ),
                  const SizedBox(height: 14),
                  _buildPromoRow(),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle('Rincian Harga'),
                  const SizedBox(height: 12),
                  _priceRow('Tiket ($_seatCount Kursi)',
                      _formatRupiah(_subtotalTiket)),
                  if (_discountAmount > 0) ...[
                    const SizedBox(height: 8),
                    _priceRow(
                      _appliedPromoCode != null
                          ? 'Diskon Promo ($_appliedPromoCode)'
                          : 'Diskon Promo',
                      '- ${_formatRupiah(_discountAmount)}',
                      labelWeight: FontWeight.w500,
                      labelColor: const Color(0xFF059669),
                      valueColor: const Color(0xFF059669),
                    ),
                  ],
                  const Divider(height: 22, color: Color(0xFFE2E8F0)),
                  _priceRow(
                    'Total',
                    _formatRupiah(_totalPembayaran),
                    labelSize: 13.5,
                    valueSize: 14,
                    labelWeight: FontWeight.bold,
                    valueWeight: FontWeight.bold,
                    labelColor: const Color(0xFF1E293B),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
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
                      const Icon(LucideIcons.info,
                          size: 15, color: Color(0xFFEF4444)),
                      const SizedBox(width: 6),
                      Text(
                        'Syarat dan Ketentuan',
                        style: _txt(12,
                            weight: FontWeight.bold,
                            color: const Color(0xFFDC2626)),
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
                    style: _txt(10.5,
                        height: 1.45, color: const Color(0xFF475569)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Checkbox(
                  value: _agreedTerms,
                  activeColor: _orange,
                  onChanged: (v) => setState(() {
                    _agreedTerms = v ?? false;
                    _syncFormErrorIfComplete();
                  }),
                ),
                Expanded(
                  child: Text(
                    'Saya telah membaca dan menyetujui syarat & Ketentuan yang berlaku',
                    style: _txt(11, color: const Color(0xFF475569)),
                  ),
                ),
              ],
            ),
            if (_formErrorMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                _formErrorMessage!,
                style: _txt(11.5,
                    weight: FontWeight.w500, color: const Color(0xFFDC2626)),
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmittingBooking ? null : _handleProceedToPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ready ? _orange : const Color(0xFFCBD5E1),
                  disabledBackgroundColor: const Color(0xFFCBD5E1),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _isSubmittingBooking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lanjut Ke Pembayaran',
                            style: _txt(13.5,
                                weight: FontWeight.bold, color: Colors.white),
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
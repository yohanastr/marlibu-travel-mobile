import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_config.dart';
import '../../services/private_trip_payment_service.dart';
import 'status_pembayaran_screen.dart';

class DetailPembayaranScreen extends StatefulWidget {
  final String metode;
  final String totalBayar;
  final int? bookingId;
  final double? amount;
  final int? paymentId;
  final String? authToken;
  final String? kodeBooking;
  final bool isPrivateTrip;
  final Map? pendingBookingData;

  const DetailPembayaranScreen({
    super.key,
    required this.metode,
    this.totalBayar = 'Rp 455.000',
    this.bookingId,
    this.amount,
    this.paymentId,
    this.authToken,
    this.kodeBooking,
    this.isPrivateTrip = false,
    this.pendingBookingData,
  });

  @override
  State<DetailPembayaranScreen> createState() =>
      _DetailPembayaranScreenState();
}

class _DetailPembayaranScreenState extends State<DetailPembayaranScreen> {
  static String get _apiBaseUrl => ApiConfig.serverUrl;
  static const Color _blue = Color(0xFF0077CC);
  static const Color _textColor = Color(0xFF4A5568);
  static const Color _darkText = Color(0xFF2D3748);
  static const Color _mutedText = Color(0xFF718096);

  String _selectedBank = 'BRI';
  PlatformFile? _pickedFile;

  int? _resolvedBookingId;
  String? _resolvedKodeBooking;

  bool _showError = false;
  bool _isSubmitting = false;
  bool _isLoadingSettings = true;

  String _errorMessage =
      'Upload bukti pembayaran terlebih dahulu sebelum konfirmasi.';

  String? _qrisUrl;
  String _danaNumber = '0811-2345-6789';
  String _danaHolder = 'Marlibu Travel';

  Map<String, String> _bankRekening = {
    'BRI': '12345678901234',
    'BCA': '1234-5678-910',
    'Mandiri': '1370-0987-6543',
    'BNI': '0987-6543-210',
  };

  Map<String, String> _bankHolders = {
    'BRI': 'Marlibu Travel',
    'BCA': 'Marlibu Travel',
    'Mandiri': 'Marlibu Travel',
    'BNI': 'Marlibu Travel',
  };

  @override
  void initState() {
    super.initState();
    _resolvedBookingId = widget.bookingId;
    _resolvedKodeBooking = widget.kodeBooking;
    _fetchPaymentSettings();
  }

  // ==================== TOKEN & HEADER ====================

  Future<String?> _resolveAuthToken() async {
    if (widget.authToken != null &&
        widget.authToken!.trim().isNotEmpty) {
      return _cleanToken(widget.authToken!);
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      const keys = [
        'token',
        'auth_token',
        'access_token',
        'jwt_token',
        'user_token',
      ];

      for (final key in keys) {
        final token = prefs.getString(key)?.trim();

        if (token != null && token.isNotEmpty) {
          return _cleanToken(token);
        }
      }
    } catch (_) {}

    return null;
  }

  String _cleanToken(String token) {
    return token.trim().replaceFirst(
      RegExp(r'^Bearer\s+', caseSensitive: false),
      '',
    );
  }

  Future _buildHeaders({
    bool includeJson = true,
  }) async {
    final token = await _resolveAuthToken();

    return {
      if (includeJson) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty)
        'Authorization': 'Bearer $token',
    };
  }

  Map<String, String> _asStringHeaders(Map raw) {
    final result = <String, String>{};
    raw.forEach((key, value) {
      result[key.toString()] = value.toString();
    });
    return result;
  }

  // ==================== INFORMASI PEMBAYARAN ====================

  String _mapPaymentMethod(String method) {
    switch (method.trim().toLowerCase()) {
      case 'qris':
        return 'qris';
      case 'dana':
      case 'e-wallet':
      case 'e_wallet':
      case 'ewallet':
        return 'e_wallet';
      case 'transfer bank':
      case 'bank_transfer':
      case 'bank transfer':
      default:
        return 'bank_transfer';
    }
  }

  double _resolveAmount() {
    if (widget.amount != null && widget.amount! > 0) {
      return widget.amount!;
    }

    final digits = widget.totalBayar.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    return double.tryParse(digits) ?? 0;
  }

  String get _appBarTitle {
    if (widget.metode == 'Qris') return 'Via Qris';
    if (widget.metode == 'Dana') return 'Bayar Via Dana';
    return 'Transfer Bank';
  }

  Future<void> _fetchPaymentSettings() async {
    try {
      final rawHeaders = await _buildHeaders(includeJson: false);
      final response = await http
          .get(
            Uri.parse('$_apiBaseUrl/api/settings'),
            headers: _asStringHeaders(rawHeaders),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map ? decoded['data'] : null;

        if (data is Map) {
          final accounts = <String, String>{};
          final holders = <String, String>{};

          final rawAccounts = data['bank_accounts'];
          List<dynamic> accountList = [];

          if (rawAccounts is List) {
            accountList = rawAccounts;
          } else if (rawAccounts is String &&
              rawAccounts.trim().isNotEmpty) {
            final parsed = jsonDecode(rawAccounts);
            if (parsed is List) accountList = parsed;
          }

          for (final item in accountList) {
            if (item is! Map) continue;

            final bank = (item['bank_name'] ?? '').toString().trim();
            final number =
                (item['account_number'] ?? '').toString().trim();
            final holder =
                (item['account_holder'] ?? 'Marlibu Travel')
                    .toString()
                    .trim();

            if (bank.isNotEmpty && number.isNotEmpty) {
              accounts[bank] = number;
              holders[bank] =
                  holder.isEmpty ? 'Marlibu Travel' : holder;
            }
          }

          final singleBank =
              (data['bank_name'] ?? '').toString().trim();
          final singleNumber =
              (data['account_number'] ?? '').toString().trim();
          final singleHolder =
              (data['account_holder'] ?? 'Marlibu Travel')
                  .toString()
                  .trim();

          if (singleBank.isNotEmpty && singleNumber.isNotEmpty) {
            accounts.putIfAbsent(singleBank, () => singleNumber);
            holders.putIfAbsent(
              singleBank,
              () => singleHolder.isEmpty
                  ? 'Marlibu Travel'
                  : singleHolder,
            );
          }

          // Baca daftar ewallets dari API settings
          final rawEwallets = data['ewallets'] ?? data['e_wallets'];
          List<dynamic> walletList = [];

          if (rawEwallets is List) {
            walletList = rawEwallets;
          } else if (rawEwallets is String &&
              rawEwallets.trim().isNotEmpty) {
            try {
              final parsedWallets = jsonDecode(rawEwallets);
              if (parsedWallets is List) walletList = parsedWallets;
            } catch (_) {}
          }

          dynamic danaWallet;
          for (final w in walletList) {
            if (w is Map) {
              final provider = (w['provider'] ??
                      w['wallet_name'] ??
                      w['walletName'] ??
                      '')
                  .toString()
                  .trim()
                  .toUpperCase();
              if (provider == 'DANA') {
                danaWallet = w;
                break;
              }
            }
          }
          danaWallet ??= walletList.isNotEmpty ? walletList.first : null;

          final fetchedDanaNumber = danaWallet is Map
              ? (danaWallet['account_number'] ??
                      danaWallet['accountNumber'] ??
                      danaWallet['phone'] ??
                      '')
                  .toString()
                  .trim()
              : (data['dana_number'] ?? '').toString().trim();

          final fetchedDanaHolder = danaWallet is Map
              ? (danaWallet['account_holder'] ??
                      danaWallet['accountHolder'] ??
                      '')
                  .toString()
                  .trim()
              : (data['dana_holder'] ?? '').toString().trim();

          final qris = (data['qris_url'] ?? '').toString().trim();

          if (!mounted) return;

          setState(() {
            if (accounts.isNotEmpty) {
              _bankRekening = accounts;
              _bankHolders = holders;

              if (!_bankRekening.containsKey(_selectedBank)) {
                _selectedBank = _bankRekening.keys.first;
              }
            }

            if (fetchedDanaNumber.isNotEmpty) {
              _danaNumber = fetchedDanaNumber;
            }
            if (fetchedDanaHolder.isNotEmpty) {
              _danaHolder = fetchedDanaHolder;
            }

            _qrisUrl = qris.isEmpty ? null : qris;
            _isLoadingSettings = false;
          });

          return;
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => _isLoadingSettings = false);
  }

  // ==================== SALIN INFORMASI ====================

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label berhasil disalin ($text)',
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: _blue,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ==================== PILIH FILE ====================

  Future<void> _pickFile() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception(
          'File tidak dapat dibaca. Silakan pilih ulang bukti pembayaran.',
        );
      }

      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('Ukuran file melebihi batas maksimal 5MB.');
      }

      if (!mounted) return;

      setState(() {
        _pickedFile = file;
        _showError = false;
        _errorMessage =
            'Upload bukti pembayaran terlebih dahulu sebelum konfirmasi.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _pickedFile = null;
        _showError = true;
        _errorMessage = e
            .toString()
            .replaceFirst('Exception: ', '')
            .trim();
      });
    }
  }

  String _mimeTypeForExtension(String? extension) {
    switch ((extension ?? '').toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  // ==================== BUAT BOOKING JIKA PENDING ====================

  Future<int?> _createBookingFromPendingData() async {
    final pending = widget.pendingBookingData;
    if (pending == null || pending.isEmpty) return null;

    final bodyMap = <dynamic, dynamic>{};
    pending.forEach((k, v) {
      bodyMap[k.toString()] = v;
    });

    final rawHeaders = await _buildHeaders();
    final response = await http
        .post(
          Uri.parse('$_apiBaseUrl/api/bookings'),
          headers: _asStringHeaders(rawHeaders),
          body: jsonEncode(bodyMap),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      try {
        final err = jsonDecode(response.body);
        if (err is Map && err['message'] != null) {
          throw Exception(err['message'].toString());
        }
      } catch (e) {
        if (e is Exception) rethrow;
      }
      throw Exception('Gagal membuat booking (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    dynamic container = decoded;
    if (decoded is Map && decoded['data'] is Map) {
      container = decoded['data'];
    }

    if (container is Map) {
      final rawId = container['id'] ??
          container['booking_id'] ??
          container['bookingId'];
      final parsedId = rawId is int
          ? rawId
          : int.tryParse(rawId?.toString() ?? '');

      final code = (container['booking_code'] ??
              container['bookingCode'] ??
              container['kode_booking'] ??
              '')
          .toString()
          .trim();

      if (code.isNotEmpty) {
        _resolvedKodeBooking = code;
      }

      if (parsedId != null && parsedId > 0) {
        _resolvedBookingId = parsedId;
        return parsedId;
      }
    }

    return null;
  }

  // ==================== KIRIM BUKTI PEMBAYARAN ====================

  Future<String> _submitPaymentProofToBackend() async {
    final file = _pickedFile;

    if (file == null) {
      return 'File bukti pembayaran tidak ditemukan.';
    }

    // Upload khusus Private Trip.
    if (widget.isPrivateTrip) {
      final code =
          (_resolvedKodeBooking ?? widget.kodeBooking)?.trim() ?? '';

      if (code.isEmpty) {
        return 'Kode booking tidak ditemukan. Silakan ulangi proses pemesanan.';
      }

      try {
        await PrivateTripPaymentService().uploadProof(
          bookingCode: code,
          selectedMethod: widget.metode,
          file: file,
          transactionReference:
              widget.metode == 'Transfer Bank' ? _selectedBank : null,
        );

        return '';
      } catch (e) {
        final message =
            e.toString().replaceFirst('Exception: ', '').trim();

        return message.isEmpty
            ? 'Gagal mengirim bukti pembayaran.'
            : message;
      }
    }

    // Upload pembayaran booking reguler.
    int? bookingId = _resolvedBookingId ?? widget.bookingId;

    if ((bookingId == null || bookingId <= 0) &&
        widget.pendingBookingData != null &&
        widget.pendingBookingData!.isNotEmpty) {
      try {
        bookingId = await _createBookingFromPendingData();
      } catch (e) {
        return e.toString().replaceFirst('Exception: ', '').trim();
      }
    }

    if (bookingId == null || bookingId <= 0) {
      return 'Booking ID tidak ditemukan. Silakan ulangi proses pemesanan.';
    }

    final amount = _resolveAmount();

    if (amount <= 0) {
      return 'Nominal pembayaran tidak valid.';
    }

    try {
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        return 'File bukti pembayaran kosong atau tidak dapat dibaca.';
      }

      if (bytes.length > 5 * 1024 * 1024) {
        return 'Ukuran file melebihi batas maksimal 5MB.';
      }

      final mime = _mimeTypeForExtension(file.extension);
      final proof = 'data:$mime;base64,${base64Encode(bytes)}';
      final method = _mapPaymentMethod(widget.metode);
      final paymentCode =
          'PAY-${DateTime.now().millisecondsSinceEpoch}';

      final payload = {
        'payment_code': paymentCode,
        'booking_id': bookingId,
        'payment_method': method,
        'amount': amount,
        'proof_url': proof,
        'transaction_reference':
            method == 'bank_transfer' ? _selectedBank : paymentCode,
      };

      final rawHeaders = await _buildHeaders();
      final response = await http
          .post(
            Uri.parse('$_apiBaseUrl/api/payments'),
            headers: _asStringHeaders(rawHeaders),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 &&
          response.statusCode < 300) {
        return '';
      }

      try {
        final error = jsonDecode(response.body);

        if (error is Map && error['message'] != null) {
          return error['message'].toString();
        }
      } catch (_) {}

      return 'Gagal menyimpan bukti ke server (${response.statusCode}).';
    } catch (e) {
      return 'Gagal mengirim bukti pembayaran: $e';
    }
  }

  // ==================== KONFIRMASI ====================

  Future<void> _handleKonfirmasi() async {
    if (_pickedFile == null) {
      setState(() {
        _showError = true;
        _errorMessage =
            'Upload bukti pembayaran terlebih dahulu sebelum konfirmasi.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _showError = false;
    });

    final error = await _submitPaymentProofToBackend();

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (error.isNotEmpty) {
      setState(() {
        _showError = true;
        _errorMessage = error;
      });
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatusPembayaranScreen(
          kodeBooking: _resolvedKodeBooking ?? widget.kodeBooking ?? 'JNT-R0TE23',
        ),
      ),
    );
  }

  // ==================== PREVIEW QRIS ====================

  Widget _qrisFallback() => const Icon(
        LucideIcons.qrCode,
        size: 210,
        color: Colors.black,
      );

  Widget _buildQrisPreview() {
    if (_isLoadingSettings) {
      return const SizedBox(
        height: 210,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final raw = _qrisUrl?.trim() ?? '';

    if (raw.isEmpty) return _qrisFallback();

    if (raw.startsWith('data:image')) {
      final index = raw.indexOf(',');
      if (index == -1) return _qrisFallback();

      try {
        final bytes = base64Decode(raw.substring(index + 1));

        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            width: 210,
            height: 210,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _qrisFallback(),
          ),
        );
      } catch (_) {
        return _qrisFallback();
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        raw,
        width: 210,
        height: 210,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _qrisFallback(),
      ),
    );
  }

  // ==================== WIDGET UMUM ====================

  Widget _card(
    Widget child, {
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            spreadRadius: 1,
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  BoxDecoration _innerBox() {
    return BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.bold,
        color: _textColor,
      ),
    );
  }

  Widget _instructionText() {
    return Text(
      'Transfer Nominal Unik & Tepat Agar Verifikasi\nOtomatis Berhasil',
      style: GoogleFonts.poppins(
        fontSize: 11,
        color: _textColor,
        height: 1.4,
      ),
    );
  }

  // ==================== KARTU QRIS ====================

  Widget _buildQrisCard() {
    return _card(
      Column(
        children: [
          _sectionTitle('Scan Qris Di Bawah Ini'),
          const SizedBox(height: 18),
          _buildQrisPreview(),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFD9D9D9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                'ID Transaksi: JNT-QR-H6QFO0',
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),
            ),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 22,
      ),
    );
  }

  // ==================== KARTU DANA ====================

  Widget _buildDanaCard() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 44,
                decoration: _innerBox(),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      LucideIcons.wallet,
                      size: 20,
                      color: Color(0xFF118EEA),
                    ),
                    Text(
                      'DANA',
                      style: GoogleFonts.poppins(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF118EEA),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Text(
                'Bayar Via Dana',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _accountBox(
            'Nomor Dana',
            _danaNumber,
            _danaHolder,
          ),
          const SizedBox(height: 14),
          _totalBox(widget.totalBayar),
          const SizedBox(height: 14),
          _instructionText(),
        ],
      ),
    );
  }

  // ==================== KARTU TRANSFER BANK ====================

  Widget _buildBankCard() {
    final entries = _bankRekening.entries.toList();
    final number = _bankRekening[_selectedBank] ?? '-';
    final holder = _bankHolders[_selectedBank] ?? 'Marlibu Travel';

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Pilih Bank Tujuan'),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: entries.asMap().entries.map((entry) {
                final index = entry.key;
                final bank = entry.value.key;
                final selected = _selectedBank == bank;

                return GestureDetector(
                  onTap: () => setState(() => _selectedBank = bank),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    margin: EdgeInsets.only(
                      right: index == entries.length - 1 ? 0 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? _blue : Colors.transparent,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        bank,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF00529C),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          _accountBox(
            'Nomor Rekening $_selectedBank',
            number,
            holder,
          ),
          const SizedBox(height: 14),
          _totalBox(widget.totalBayar),
          const SizedBox(height: 14),
          _instructionText(),
        ],
      ),
    );
  }

  // ==================== KOTAK REKENING ====================

  Widget _accountBox(
    String title,
    String number,
    String holder,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: _innerBox(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: _mutedText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  number,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _darkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'a.n. $holder',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: _mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _copy(number, title),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF2B7AC0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Salin',
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TOTAL PEMBAYARAN ====================

  Widget _totalBox(String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: _innerBox(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total Transfer',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: _mutedText,
            ),
          ),
          Text(
            amount,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _darkText,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== UPLOAD BUKTI ====================

  Widget _buildUploadCard(bool isUploaded) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  LucideIcons.upload,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Bukti Pembayaran',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: _darkText,
                      ),
                    ),
                    Text(
                      'JPG, PNG, Atau PDF. Maks. 5MB',
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _isSubmitting ? null : _pickFile,
            child: CustomPaint(
              painter: _DashedRectPainter(
                color: isUploaded ? _blue : _textColor,
              ),
              child: Container(
                height: 155,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isUploaded
                      ? const Color(0xFFF0F7FF)
                      : const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!isUploaded) ...[
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF2563EB),
                              Color(0xFF22C55E),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          LucideIcons.image,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tap Untuk Upload Screenshot',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: _textColor,
                        ),
                      ),
                    ] else ...[
                      const Icon(
                        LucideIcons.fileCheck2,
                        color: _blue,
                        size: 42,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _pickedFile!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap untuk mengganti file',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== PESAN ERROR ====================

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8E8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFF87171),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.info,
            color: Color(0xFFDC2626),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bukti pembayaran belum valid',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _errorMessage,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: const Color(0xFFDC2626),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TOMBOL KONFIRMASI ====================

  Widget _buildSubmitButton(bool isUploaded) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor:
              isUploaded ? const Color(0xFFFF8A3D) : const Color(0xFFD9D9D9),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: _isSubmitting ? null : _handleKonfirmasi,
        child: _isSubmitting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(
                'Upload Bukti Pembayaran',
                style: GoogleFonts.poppins(
                  color: isUploaded ? Colors.white : _textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
      ),
    );
  }

  // ==================== TAMPILAN UTAMA ====================

  @override
  Widget build(BuildContext context) {
    final isUploaded = _pickedFile != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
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
          _appBarTitle,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.metode == 'Qris') _buildQrisCard(),
            if (widget.metode == 'Dana') _buildDanaCard(),
            if (widget.metode == 'Transfer Bank') _buildBankCard(),

            const SizedBox(height: 22),

            _buildUploadCard(isUploaded),

            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Pembayaran akan diverifikasi dalam 1x24 jam.\nKonfirmasi pesanan akan dikirim melalui notifikasi.',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: _mutedText,
                  height: 1.4,
                ),
              ),
            ),

            if (_showError) ...[
              const SizedBox(height: 14),
              _buildErrorCard(),
            ],

            const SizedBox(height: 20),

            _buildSubmitButton(isUploaded),
          ],
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;
  final double radius;

  const _DashedRectPainter({
    required this.color,
    this.strokeWidth = 1.4,
    this.dashLength = 6,
    this.gapLength = 4,
    this.radius = 14,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final nextDistance = math.min(distance + dashLength, metric.length);
        canvas.drawPath(
          metric.extractPath(distance, nextDistance),
          paint,
        );
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength ||
        oldDelegate.radius != radius;
  }
}
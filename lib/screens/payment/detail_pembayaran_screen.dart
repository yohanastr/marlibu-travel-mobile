import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'status_pembayaran_screen.dart';

class DetailPembayaranScreen extends StatefulWidget {
  final String metode;
  final String totalBayar;
  final int? bookingId;
  final double? amount;
  final int? paymentId;
  final String? authToken;

  const DetailPembayaranScreen({
    super.key,
    required this.metode,
    this.totalBayar = 'Rp 455.000',
    this.bookingId,
    this.amount,
    this.paymentId,
    this.authToken,
  });

  @override
  State<DetailPembayaranScreen> createState() => _DetailPembayaranScreenState();
}

class _DetailPembayaranScreenState extends State<DetailPembayaranScreen> {
  static const String _apiBaseUrl = 'http://localhost:5001';

  String _selectedBank = 'BRI';
  PlatformFile? _pickedFile;
  bool _showError = false;
  bool _isSubmitting = false;
  String _errorMessage = 'Upload bukti pembayaran terlebih dahulu sebelum konfirmasi.';

  bool _isLoadingSettings = true;
  String? _qrisUrl;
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
    _fetchPaymentSettings();
  }

  Future<String?> _resolveAuthToken() async {
    if (widget.authToken != null && widget.authToken!.trim().isNotEmpty) {
      return widget.authToken!
          .trim()
          .replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      const candidateKeys = ['token', 'auth_token', 'access_token', 'jwt_token', 'user_token'];
      for (final key in candidateKeys) {
        final raw = prefs.getString(key)?.trim();
        if (raw != null && raw.isNotEmpty) {
          return raw.replaceFirst(RegExp(r'^Bearer\s+', caseSensitive: false), '');
        }
      }
    } catch (_) {}
    return null;
  }

  // DIPERBAIKI: Future> -> Future<Map<String, String>>
  Future<Map<String, String>> _buildHeaders({bool includeJson = true}) async {
    final token = await _resolveAuthToken();
    return <String, String>{
      if (includeJson) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  String _mapPaymentMethod(String uiMethod) {
    switch (uiMethod.trim().toLowerCase()) {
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
    final digitsOnly = widget.totalBayar.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digitsOnly) ?? 0;
  }

  Future<void> _fetchPaymentSettings() async {
    try {
      final headers = await _buildHeaders(includeJson: false);
      final response = await http
          .get(Uri.parse('$_apiBaseUrl/api/settings'), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map<String, dynamic> ? decoded['data'] : null;

        if (data is Map<String, dynamic>) {
          final Map<String, String> parsedAccounts = {};
          final Map<String, String> parsedHolders = {};

          final rawBankAccounts = data['bank_accounts'];
          List<dynamic> accountList = [];

          if (rawBankAccounts is List) {
            accountList = rawBankAccounts;
          } else if (rawBankAccounts is String && rawBankAccounts.trim().isNotEmpty) {
            final parsedJson = jsonDecode(rawBankAccounts);
            if (parsedJson is List) {
              accountList = parsedJson;
            }
          }

          for (final item in accountList) {
            if (item is Map) {
              final bankName = (item['bank_name'] ?? '').toString().trim();
              final accNumber = (item['account_number'] ?? '').toString().trim();
              final accHolder = (item['account_holder'] ?? 'Marlibu Travel').toString().trim();
              if (bankName.isNotEmpty && accNumber.isNotEmpty) {
                parsedAccounts[bankName] = accNumber;
                parsedHolders[bankName] = accHolder.isEmpty ? 'Marlibu Travel' : accHolder;
              }
            }
          }

          final singleBank = (data['bank_name'] ?? '').toString().trim();
          final singleNumber = (data['account_number'] ?? '').toString().trim();
          final singleHolder = (data['account_holder'] ?? 'Marlibu Travel').toString().trim();
          if (singleBank.isNotEmpty && singleNumber.isNotEmpty) {
            parsedAccounts.putIfAbsent(singleBank, () => singleNumber);
            parsedHolders.putIfAbsent(
              singleBank,
              () => singleHolder.isEmpty ? 'Marlibu Travel' : singleHolder,
            );
          }

          final qrisValue = (data['qris_url'] ?? '').toString().trim();

          if (!mounted) return;
          setState(() {
            if (parsedAccounts.isNotEmpty) {
              _bankRekening = parsedAccounts;
              _bankHolders = parsedHolders;
              if (!_bankRekening.containsKey(_selectedBank)) {
                _selectedBank = _bankRekening.keys.first;
              }
            }
            _qrisUrl = qrisValue.isNotEmpty ? qrisValue : null;
            _isLoadingSettings = false;
          });
          return;
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isLoadingSettings = false;
    });
  }

  String get _appBarTitle => widget.metode == 'Qris'
      ? 'Via Qris'
      : widget.metode == 'Dana'
          ? 'Bayar Via Dana'
          : 'Transfer Bank';

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$label berhasil disalin ($text)', style: GoogleFonts.poppins(fontSize: 12)),
      backgroundColor: const Color(0xFF0077CC),
      duration: const Duration(seconds: 2),
    ));
  }

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );

    if (files.isEmpty) return;

    final file = files.first;
    final int fileSize = (await file.length()) ?? 0;
    if (fileSize > 5 * 1024 * 1024) {
      setState(() {
        _pickedFile = null;
        _showError = true;
        _errorMessage = 'Ukuran file melebihi batas maksimal 5MB.';
      });
      return;
    }

    setState(() {
      _pickedFile = file;
      _showError = false;
      _errorMessage = 'Upload bukti pembayaran terlebih dahulu sebelum konfirmasi.';
    });
  }

  String _mimeTypeForExtension(String? ext) {
    switch ((ext ?? '').toLowerCase()) {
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

  Future<String> _submitPaymentProofToBackend() async {
    final file = _pickedFile;
    if (file == null) return 'File bukti pembayaran tidak ditemukan.';

    final resolvedBookingId = widget.bookingId;
    if (resolvedBookingId == null || resolvedBookingId <= 0) {
      return 'Booking ID tidak ditemukan. Silakan ulangi proses pemesanan.';
    }

    final resolvedAmount = _resolveAmount();
    if (resolvedAmount <= 0) {
      return 'Nominal pembayaran tidak valid.';
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return 'File bukti pembayaran kosong atau tidak dapat dibaca.';

    final mime = _mimeTypeForExtension(file.extension);
    final base64DataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
    final mappedMethod = _mapPaymentMethod(widget.metode);
    final headers = await _buildHeaders(includeJson: true);
    final paymentCode = 'PAY-${DateTime.now().millisecondsSinceEpoch}';

    final payload = <String, dynamic>{
      'payment_code': paymentCode,
      'booking_id': resolvedBookingId,
      'payment_method': mappedMethod,
      'amount': resolvedAmount,
      'proof_url': base64DataUrl,
      'transaction_reference': mappedMethod == 'bank_transfer' ? _selectedBank : paymentCode,
    };

    try {
      final response = await http
          .post(
            Uri.parse('$_apiBaseUrl/api/payments'),
            headers: headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return '';
      }

      try {
        final errBody = jsonDecode(response.body);
        if (errBody is Map && errBody['message'] != null) {
          return errBody['message'].toString();
        }
      } catch (_) {}

      return 'Gagal menyimpan bukti ke server (${response.statusCode}).';
    } catch (_) {
      return 'Gagal terhubung ke server pembayaran.';
    }
  }

  Future<void> _handleKonfirmasi() async {
    if (_pickedFile == null) {
      setState(() {
        _showError = true;
        _errorMessage = 'Upload bukti pembayaran terlebih dahulu sebelum konfirmasi.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _showError = false;
    });

    final errorText = await _submitPaymentProofToBackend();

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });

    if (errorText.isNotEmpty) {
      setState(() {
        _showError = true;
        _errorMessage = errorText;
      });
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatusPembayaranScreen(
          kodeBooking: widget.kodeBooking ?? 'JNT-R0TE23',
        ),
      ),
    );
  }

  Widget _buildQrisPreview() {
    if (_isLoadingSettings) {
      return const SizedBox(
        height: 210,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final raw = _qrisUrl?.trim() ?? '';
    if (raw.isEmpty) {
      return const Icon(LucideIcons.qrCode, size: 210, color: Colors.black);
    }

    if (raw.startsWith('data:image')) {
      final commaIndex = raw.indexOf(',');
      if (commaIndex == -1) {
        return const Icon(LucideIcons.qrCode, size: 210, color: Colors.black);
      }
      try {
        final bytes = base64Decode(raw.substring(commaIndex + 1));
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            width: 210,
            height: 210,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(LucideIcons.qrCode, size: 210, color: Colors.black),
          ),
        );
      } catch (_) {
        return const Icon(LucideIcons.qrCode, size: 210, color: Colors.black);
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        raw,
        width: 210,
        height: 210,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(LucideIcons.qrCode, size: 210, color: Colors.black),
      ),
    );
  }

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
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black, size: 26),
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.metode == 'Qris') _buildQrisCard(),
          if (widget.metode == 'Dana') _buildDanaCard(),
          if (widget.metode == 'Transfer Bank') _buildBankCard(),
          const SizedBox(height: 22),

          _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(LucideIcons.upload, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    'Upload Bukti Pembayaran',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF2D3748),
                    ),
                  ),
                  Text(
                    'JPG, PNG, Atau PDF. Maks. 5MB',
                    style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF718096)),
                  ),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickFile,
              child: CustomPaint(
                painter: _DashedRectPainter(
                  color: isUploaded ? const Color(0xFF0077CC) : const Color(0xFF4A5568),
                ),
                child: Container(
                  height: 155,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isUploaded ? const Color(0xFFF0F7FF) : const Color(0xFFFAFAFA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (!isUploaded) ...[
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2563EB), Color(0xFF22C55E)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(LucideIcons.image, color: Colors.white, size: 30),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Tap Untuk Upload Screenshot',
                        style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF4A5568)),
                      ),
                    ] else ...[
                      const Icon(LucideIcons.fileCheck2, color: Color(0xFF0077CC), size: 42),
                      const SizedBox(height: 10),
                      Text(
                        _pickedFile!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0077CC),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap untuk mengganti file',
                        style: GoogleFonts.poppins(fontSize: 10.5, color: const Color(0xFF718096)),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ])),
          const SizedBox(height: 16),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Pembayaran akan diverifikasi dalam 1x24 jam.\nKonfirmasi pesanan akan dikirim melalui notifikasi.',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: const Color(0xFF4A5568),
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (_showError) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFDE8E8),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF87171), width: 1.2),
              ),
              child: Row(children: [
                const Icon(LucideIcons.info, color: Color(0xFFDC2626), size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          SizedBox(
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isUploaded ? const Color(0xFFFF8A3D) : const Color(0xFFD9D9D9),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: _isSubmitting ? null : _handleKonfirmasi,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      'Upload Bukti Pembayaran',
                      style: GoogleFonts.poppins(
                        color: isUploaded ? Colors.white : const Color(0xFF4A5568),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildQrisCard() => _card(
        Column(children: [
          Text(
            'Scan Qris Di Bawah Ini',
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF4A5568),
            ),
          ),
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
                  color: const Color(0xFF4A5568),
                ),
              ),
            ),
          ),
        ]),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      );

  Widget _buildDanaCard() => _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 54,
            height: 44,
            decoration: _innerBox(),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(LucideIcons.wallet, size: 20, color: Color(0xFF118EEA)),
              Text(
                'DANA',
                style: GoogleFonts.poppins(
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF118EEA),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 14),
          Text(
            'Bayar Via Dana',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF4A5568),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        _accountBox('Nomor Dana', '0811-2345-6789', 'Marlibo Travel'),
        const SizedBox(height: 14),
        _totalBox(widget.totalBayar),
        const SizedBox(height: 14),
        Text(
          'Transfer Nominal Unik & Tepat Agar Verifikasi\nOtomatis Berhasil',
          style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF4A5568), height: 1.4),
        ),
      ]));

  Widget _buildBankCard() {
    final bankEntries = _bankRekening.entries.toList();
    final activeNumber = _bankRekening[_selectedBank] ?? '-';
    final activeHolder = _bankHolders[_selectedBank] ?? 'Marlibu Travel';

    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        'Pilih Bank Tujuan',
        style: GoogleFonts.poppins(
          fontSize: 13.5,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF4A5568),
        ),
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: bankEntries.asMap().entries.map((entry) {
            final idx = entry.key;
            final bankName = entry.value.key;
            final isSelected = _selectedBank == bankName;
            return GestureDetector(
              onTap: () => setState(() => _selectedBank = bankName),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                margin: EdgeInsets.only(right: idx == bankEntries.length - 1 ? 0 : 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF0077CC) : Colors.transparent,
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
                    bankName,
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
      _accountBox('Nomor Rekening $_selectedBank', activeNumber, activeHolder),
      const SizedBox(height: 14),
      _totalBox(widget.totalBayar),
      const SizedBox(height: 14),
      Text(
        'Transfer Nominal Unik & Tepat Agar Verifikasi\nOtomatis Berhasil',
        style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF4A5568), height: 1.4),
      ),
    ]));
  }

  Widget _accountBox(String title, String number, String holder) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: _innerBox(),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF718096))),
              const SizedBox(height: 2),
              Text(
                number,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2D3748),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'a.n. $holder',
                style: GoogleFonts.poppins(fontSize: 11, color: const Color(0xFF718096)),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _copy(number, title),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
        ]),
      );

  Widget _totalBox(String amount) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: _innerBox(),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Total Transfer', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF718096))),
          Text(
            amount,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF2D3748),
            ),
          ),
        ]),
      );

  Widget _card(Widget child, {EdgeInsetsGeometry padding = const EdgeInsets.all(18)}) => Container(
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

  BoxDecoration _innerBox() => BoxDecoration(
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

class _DashedRectPainter extends CustomPainter {
  final Color color;
  _DashedRectPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    for (final m in path.computeMetrics()) {
      for (double d = 0.0; d < m.length; d += 10.0) {
        canvas.drawPath(m.extractPath(d, (d + 5.0).clamp(0.0, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter old) => old.color != color;
}
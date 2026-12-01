import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../services/refund_service.dart';

class DetailRefundScreen extends StatefulWidget {
  final String kodeBooking;
  final String nomorTelepon;
  final String? alasan;
  final String penjelasan;
  final String? metode;

  const DetailRefundScreen({
    super.key,
    this.kodeBooking = '',
    this.nomorTelepon = '',
    this.alasan,
    this.penjelasan = '',
    this.metode,
  });

  @override
  State<DetailRefundScreen> createState() => _DetailRefundScreenState();
}

class _DetailRefundScreenState extends State<DetailRefundScreen>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _telpCtrl;
  late final TextEditingController _ketCtrl;
  final _rekeningCtrl = TextEditingController();
  final _refundService = RefundService();

  late final AnimationController _animController;
  late final Animation<double> _circleScale;
  late final Animation<double> _checkProgress;

  String? _alasan;
  String? _metode;
  bool _isLoading = false;
  bool _isSubmitted = false;

  final _listAlasan = [
    'Perubahan Rencana / Jadwal Acara',
    'Kesalahan Tanggal atau Rute Booking',
    'Ada Kendala / Keadaan Darurat',
    'Menemukan Harga Lain yang Lebih Murah',
    'Ingin Mengubah Jenis Armada',
  ];

  final _banks = [
    ('BCA', Color(0xFF00529C)),
    ('Mandiri', Color(0xFF003D79)),
    ('BNI', Color(0xFFE55300)),
    ('BRI', Color(0xFF00529C)),
    ('DANA', Color(0xFF118EEA)),
  ];

  bool get _isTelpValid => RegExp(r'^[0-9]+$').hasMatch(_telpCtrl.text.trim());
  String? get _telpError => _telpCtrl.text.trim().isNotEmpty && !_isTelpValid
      ? 'Hanya boleh angka'
      : null;

  @override
  void initState() {
    super.initState();
    _kodeCtrl = TextEditingController(text: widget.kodeBooking);
    _telpCtrl = TextEditingController(text: widget.nomorTelepon);
    _ketCtrl = TextEditingController(text: widget.penjelasan);
    _alasan = widget.alasan ?? _listAlasan.first;
    _metode = widget.metode;
    _telpCtrl.addListener(() => setState(() {}));

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _circleScale = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
    );
    _checkProgress = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.40, 1.0, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _telpCtrl.dispose();
    _ketCtrl.dispose();
    _rekeningCtrl.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();

    if (!_isTelpValid && _telpCtrl.text.trim().isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nomor telepon hanya boleh berisi angka.',
              style: GoogleFonts.poppins(fontSize: 12)),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_kodeCtrl.text.trim().isEmpty ||
        _telpCtrl.text.trim().isEmpty ||
        _alasan == null ||
        _metode == null ||
        _rekeningCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Harap lengkapi semua data dan nomor rekening tujuan.',
              style: GoogleFonts.poppins(fontSize: 12)),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _refundService.submitRefund(
        kodeBooking: _kodeCtrl.text.trim(),
        nomorTelepon: _telpCtrl.text.trim(),
        alasan: _alasan!,
        penjelasan: _ketCtrl.text.trim(),
        metode: _metode!,
        nomorRekening: _rekeningCtrl.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        setState(() => _isSubmitted = true);
        _animController.forward(from: 0.0);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message']?.toString() ?? 'Gagal mengajukan refund',
              style: GoogleFonts.poppins(fontSize: 12),
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSubmitted) return _buildSuccessView();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black, size: 26),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Ajukan Pengembalian Dana',
          style: GoogleFonts.poppins(
              color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16.5),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _infoBox(),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _fieldCol('Kode Booking', _kodeCtrl, 'Contoh: MLB-1024')),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldCol('Nomor Telepon', _telpCtrl, '08xxxxxxxxxx',
                        isPhone: true, error: _telpError),
                    if (_telpError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5, left: 2),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.circleAlert,
                                size: 13, color: Color(0xFFDC2626)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _telpError!,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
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
          const SizedBox(height: 16),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Detail Masalah',
                    style: GoogleFonts.poppins(
                        fontSize: 13.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Pilih Alasan',
                    style: GoogleFonts.poppins(
                        fontSize: 11.5, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _alasan,
                      dropdownColor: Colors.white,
                      icon: const Icon(LucideIcons.chevronDown, size: 18),
                      items: _listAlasan
                          .map((e) => DropdownMenuItem(
                              value: e,
                              child: Text(e, style: GoogleFonts.poppins(fontSize: 11.5))))
                          .toList(),
                      onChanged: (v) => setState(() => _alasan = v),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Informasi Tambahan',
                    style: GoogleFonts.poppins(
                        fontSize: 13.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Penjelasan Masalah',
                    style: GoogleFonts.poppins(
                        fontSize: 11.5, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _ketCtrl,
                  maxLines: 3,
                  style: GoogleFonts.poppins(fontSize: 12),
                  decoration: _inputDeco(
                      'Tuliskan detail masalah Anda di sini...',
                      vPad: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tujuan Pengembalian Dana',
                    style: GoogleFonts.poppins(
                        fontSize: 13.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Metode Pengembalian Dana',
                    style: GoogleFonts.poppins(
                        fontSize: 11.5, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _metode,
                      dropdownColor: Colors.white,
                      hint: Text('Tujuan Pengembalian Dana',
                          style: GoogleFonts.poppins(
                              fontSize: 11.5, color: Colors.grey.shade600)),
                      icon: const Icon(LucideIcons.chevronDown, size: 18),
                      items: _banks
                          .map((b) => DropdownMenuItem(
                                value: b.$1,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    border:
                                        Border.all(color: b.$2.withOpacity(0.4)),
                                  ),
                                  child: Text(b.$1,
                                      style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: b.$2)),
                                ),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _metode = v),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_metode != null) ...[
            const SizedBox(height: 14),
            Text(
              _metode == 'DANA' ? 'Nomor DANA :' : 'Nomor Tujuan :',
              style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _rekeningCtrl,
              keyboardType: TextInputType.number,
              style: GoogleFonts.poppins(fontSize: 12),
              decoration: _inputDeco(
                _metode == 'DANA'
                    ? 'Masukan nomor DANA...'
                    : 'Masukan no rekening...',
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF852D),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      _metode == null ? 'Lanjut isi form' : 'Selesai',
                      style: GoogleFonts.poppins(
                          fontSize: 14, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() => Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _animController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _circleScale.value,
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: const BoxDecoration(
                          color: Color(0xFF2ED573),
                          shape: BoxShape.circle,
                        ),
                        child: CustomPaint(
                          painter: _AnimatedCheckPainter(_checkProgress.value),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Form Refund Berhasil\nTerkirim',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      height: 1.3),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tunggu konfirmasi dari admin 1x24 jam',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: const Color(0xFF718096)),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.popUntil(context, (route) => route.isFirst),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF852D),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                    ),
                    child: Text('Kembali Ke Beranda',
                        style: GoogleFonts.poppins(
                            fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _infoBox() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade300),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(LucideIcons.info, color: Color(0xFF0077CC), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Informasi Pengembalian Dana (Refund)',
                      style: GoogleFonts.poppins(
                          fontSize: 12.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Pengembalian dana untuk pembatalan tiket adalah 75% dari harga tiket (potongan biaya administrasi 25%). Proses pengembalian dana memerlukan waktu 24 jam.',
                    style: GoogleFonts.poppins(
                        fontSize: 11, height: 1.4, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _fieldCol(String label, TextEditingController ctrl, String hint,
          {bool isPhone = false, String? error}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 11.5, color: Colors.grey.shade700)),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            keyboardType: isPhone ? TextInputType.phone : TextInputType.text,
            style: GoogleFonts.poppins(fontSize: 12),
            decoration: _inputDeco(hint, error: error),
          ),
        ],
      );

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 14,
                offset: const Offset(0, 4))
          ],
        ),
        child: child,
      );

  InputDecoration _inputDeco(String hint, {double vPad = 11, String? error}) =>
      InputDecoration(
        hintText: hint,
        hintStyle:
            GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade500),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: vPad),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
              color: error != null
                  ? const Color(0xFFDC2626)
                  : Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
              color: error != null
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF0077CC),
              width: 1.3),
        ),
      );
}

class _AnimatedCheckPainter extends CustomPainter {
  final double progress;
  _AnimatedCheckPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width * 0.29, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.72, size.height * 0.36);

    for (final metric in path.computeMetrics()) {
      final animatedPath = metric.extractPath(0.0, metric.length * progress);
      canvas.drawPath(animatedPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
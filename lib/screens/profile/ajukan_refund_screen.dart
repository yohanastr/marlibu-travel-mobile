import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'detail_refund_screen.dart';

class AjukanRefundScreen extends StatefulWidget {
  const AjukanRefundScreen({super.key});

  @override
  State<AjukanRefundScreen> createState() => _AjukanRefundScreenState();
}

class _AjukanRefundScreenState extends State<AjukanRefundScreen> {
  final _kodeCtrl = TextEditingController();
  final _telpCtrl = TextEditingController();
  final _ketCtrl = TextEditingController();
  String? _alasan;
  String? _metode;

  final _listAlasan = [
    'Perubahan Rencana / Jadwal Acara',
    'Kesalahan Tanggal atau Rute Booking',
    'Ada Kendala / Keadaan Darurat',
    'Menemukan Harga Lain yang Lebih Murah',
    'Ingin Mengubah Jenis Armada',
  ];

  final _listMetode = ['BCA', 'Mandiri', 'BNI', 'BRI', 'DANA'];

  bool get _isTelpValid => RegExp(r'^[0-9]+$').hasMatch(_telpCtrl.text.trim());
  String? get _telpError => _telpCtrl.text.trim().isNotEmpty && !_isTelpValid
      ? 'Hanya boleh angka'
      : null;

  @override
  void initState() {
    super.initState();
    _telpCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _telpCtrl.dispose();
    _ketCtrl.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_telpCtrl.text.trim().isNotEmpty && !_isTelpValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nomor telepon hanya boleh berisi angka.', style: GoogleFonts.poppins(fontSize: 12)),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailRefundScreen(
          kodeBooking: _kodeCtrl.text.trim(),
          nomorTelepon: _telpCtrl.text.trim(),
          alasan: _alasan,
          penjelasan: _ketCtrl.text.trim(),
          metode: _metode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16.5),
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
                    _fieldCol('Nomor Telepon', _telpCtrl, '08xxxxxxxxxx', isPhone: true, error: _telpError),
                    if (_telpError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5, left: 2),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.circleAlert, size: 13, color: Color(0xFFDC2626)),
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
                Text('Detail Masalah', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Pilih Alasan', style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                _dropdown('Alasan Pengembalian', _alasan, _listAlasan, (v) => setState(() => _alasan = v)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Informasi Tambahan', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Penjelasan Masalah', style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _ketCtrl,
                  maxLines: 3,
                  style: GoogleFonts.poppins(fontSize: 12),
                  decoration: _inputDeco('Tuliskan detail masalah Anda di sini...', vPad: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _card(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Metode Pengembalian Dana', style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _dropdown('Pilih Metode...', _metode, _listMetode, (v) => setState(() => _metode = v)),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _lanjut,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF852D),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('Lanjut isi form', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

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
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    'Pengembalian dana untuk pembatalan tiket adalah 75% dari harga tiket (potongan biaya administrasi 25%). Proses pengembalian dana memerlukan waktu 24 jam.',
                    style: GoogleFonts.poppins(fontSize: 11, height: 1.4, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _fieldCol(String label, TextEditingController ctrl, String hint, {bool isPhone = false, String? error}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade700)),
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
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 14, offset: const Offset(0, 4))],
        ),
        child: child,
      );

  InputDecoration _inputDeco(String hint, {double vPad = 11, String? error}) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade500),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: vPad),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: error != null ? const Color(0xFFDC2626) : Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: error != null ? const Color(0xFFDC2626) : const Color(0xFF0077CC), width: 1.3),
        ),
      );

  Widget _dropdown(String hint, String? val, List<String> items, ValueChanged<String?> onChanged) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: val,
            dropdownColor: Colors.white,
            hint: Text(hint, style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey.shade600)),
            icon: const Icon(LucideIcons.chevronDown, size: 18),
            items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: GoogleFonts.poppins(fontSize: 11.5)))).toList(),
            onChanged: onChanged,
          ),
        ),
      );
}
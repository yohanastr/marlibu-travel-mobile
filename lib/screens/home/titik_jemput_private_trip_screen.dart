import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../models/private_trip_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/private_trip_service.dart';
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
  int _maxPenumpang = 11;

  // BARU: AREA - daftar area layanan penjemputan
  static const List<Map<String, String>> _areaList = [
    {
      'value': 'malang',
      'label': 'Malang Raya',
      'detail': 'Kota Malang, Kabupaten Malang, dan Kota Batu',
    },
    {
      'value': 'surabaya',
      'label': 'Surabaya Raya',
      'detail':
          'Kota Surabaya, Kabupaten Sidoarjo, dan Kabupaten Gresik',
    },
  ];

  final PrivateTripService _service = PrivateTripService();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _hpController = TextEditingController();
  final TextEditingController _lokasiController = TextEditingController();
  final TextEditingController _linkMapsController = TextEditingController();

  int _jumlahPenumpang = 1;
  // BARU: AREA - null = belum dipilih
  String? _areaJemput;
  DateTime? _tanggalJemput;
  TimeOfDay? _jamJemput;

  String get _hp => _hpController.text.trim();

  bool get _isHpNumeric => RegExp(r'^[0-9]+$').hasMatch(_hp);

  String? get _hpError {
    if (_hp.isEmpty) return null;
    if (!_isHpNumeric) return 'Nomor HP hanya boleh berisi angka';
    if (_hp.length < 9) return 'Nomor HP minimal 9 digit';
    return null;
  }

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
    // BARU: AREA
    if (_areaJemput == null) {
      return 'Pilih area penjemputan terlebih dahulu';
    }
    if (_lokasiController.text.trim().isEmpty) {
      return 'Masukkan alamat penjemputan terlebih dahulu';
    }
    if (_linkMapsController.text.trim().isEmpty) {
      return 'Masukkan link Google Maps terlebih dahulu';
    }
    if (_tanggalJemput == null) {
      return 'Pilih tanggal penjemputan terlebih dahulu';
    }
    if (_jamJemput == null) {
      return 'Pilih jam penjemputan terlebih dahulu';
    }
    return null;
  }

  bool get _isFormValid => _firstError == null;

  @override
  void initState() {
    super.initState();

    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _hpController.text = (user['phone'] ?? '')
          .toString()
          .replaceAll(RegExp(r'[^0-9]'), '');
    }

    _namaController.addListener(_onChanged);
    _hpController.addListener(_onChanged);
    _lokasiController.addListener(_onChanged);
    _linkMapsController.addListener(_onChanged);

    _loadMaxPenumpang();
  }

  void _onChanged() => setState(() {});

  Future<void> _loadMaxPenumpang() async {
    try {
      final max = await _service.getMaxPassengers();
      if (!mounted || max < 1) return;

      setState(() {
        _maxPenumpang = max;
        if (_jumlahPenumpang > max) {
          _jumlahPenumpang = max;
        }
      });
    } catch (_) {}
  }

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
      initialDate:
          _tanggalJemput ?? DateTime.now().add(const Duration(days: 3)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0077CC),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF1A202C),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFFF8A3D),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _tanggalJemput = picked);
    }
  }

  Future<void> _pilihJam() async {
    int selectedHour = _jamJemput?.hour ?? 8;
    int selectedMinute = _jamJemput?.minute ?? 0;

    final hourController = FixedExtentScrollController(
      initialItem: selectedHour,
    );
    final minuteController = FixedExtentScrollController(
      initialItem: selectedMinute,
    );

    final TimeOfDay? picked = await showDialog<TimeOfDay>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Pilih Jam Penjemputan',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1A202C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Geser angka ke atas atau bawah untuk memilih',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 66,
                          child: Text(
                            'Jam',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF4A5568),
                            ),
                          ),
                        ),
                        const SizedBox(width: 22),
                        SizedBox(
                          width: 66,
                          child: Text(
                            'Menit',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF4A5568),
                            ),
                          ),
                        ),
                        const SizedBox(width: 34),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 150,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F1FA),
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 66,
                                child: ListWheelScrollView.useDelegate(
                                  controller: hourController,
                                  itemExtent: 44,
                                  perspective: 0.005,
                                  physics: const FixedExtentScrollPhysics(),
                                  onSelectedItemChanged: (index) {
                                    setDialogState(() => selectedHour = index);
                                  },
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 24,
                                    builder: (context, index) {
                                      final isSelected = index == selectedHour;
                                      return Center(
                                        child: Text(
                                          index.toString().padLeft(2, '0'),
                                          style: GoogleFonts.poppins(
                                            fontSize: isSelected ? 22 : 16,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? const Color(0xFF0077CC)
                                                : Colors.grey.shade400,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(
                                  ':',
                                  style: GoogleFonts.poppins(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0077CC),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 66,
                                child: ListWheelScrollView.useDelegate(
                                  controller: minuteController,
                                  itemExtent: 44,
                                  perspective: 0.005,
                                  physics: const FixedExtentScrollPhysics(),
                                  onSelectedItemChanged: (index) {
                                    setDialogState(
                                        () => selectedMinute = index);
                                  },
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 60,
                                    builder: (context, index) {
                                      final isSelected =
                                          index == selectedMinute;
                                      return Center(
                                        child: Text(
                                          index.toString().padLeft(2, '0'),
                                          style: GoogleFonts.poppins(
                                            fontSize: isSelected ? 22 : 16,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? const Color(0xFF0077CC)
                                                : Colors.grey.shade400,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'WIB',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF4A5568),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Batal',
                              style: GoogleFonts.poppins(
                                color: const Color(0xFF4A5568),
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF8A3D),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(
                                context,
                                TimeOfDay(
                                  hour: selectedHour,
                                  minute: selectedMinute,
                                ),
                              );
                            },
                            child: Text(
                              'Simpan',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    hourController.dispose();
    minuteController.dispose();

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
      pickupArea: _areaJemput!,
      tanggalJemput: _tanggalJemput!,
      jamJemput: FormatHelper.jamApi(_jamJemput!),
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
            _buildHeaderCard(),
            const SizedBox(height: 22),

            _buildInputCard(
              icon: const Icon(Icons.person_outline_rounded,
                  color: Color(0xFF0077CC), size: 28),
              label: 'Nama Lengkap',
              hint: 'Masukkan nama lengkap',
              controller: _namaController,
              keyboardType: TextInputType.name,
            ),
            const SizedBox(height: 18),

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

            _buildInfoCard(
              icon: const Icon(Icons.groups_outlined,
                  color: Color(0xFF718096), size: 28),
              label: 'Jumlah Penumpang',
              value: '$_jumlahPenumpang Orang',
              subtitle: 'Maksimal $_maxPenumpang orang',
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

            // BARU: AREA - pilihan area layanan penjemputan
            _buildAreaCard(),
            const SizedBox(height: 18),

            _buildInputCard(
              icon: const Icon(LucideIcons.mapPin,
                  color: Color(0xFFE53E3E), size: 28),
              label: 'Alamat Penjemputan',
              hint: 'Masukkan alamat penjemputan',
              controller: _lokasiController,
              keyboardType: TextInputType.streetAddress,
            ),
            const SizedBox(height: 18),

            _buildInputCard(
              icon: const Icon(Icons.link_rounded,
                  color: Color(0xFF0077CC), size: 28),
              label: 'Link Google Maps',
              hint: 'Masukkan Link Google Maps',
              controller: _linkMapsController,
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 18),

            _buildInfoCard(
              icon: const Icon(Icons.calendar_month_outlined,
                  color: Color(0xFF0077CC), size: 28),
              label: 'Tanggal Penjemputan',
              value: _tanggalJemput != null
                  ? FormatHelper.tanggal(_tanggalJemput!)
                  : 'Pilih tanggal penjemputan',
              isPlaceholder: _tanggalJemput == null,
              trailing: _ubahText(_tanggalJemput == null ? 'Pilih' : 'Ubah'),
              onTap: _pilihTanggal,
            ),
            const SizedBox(height: 18),

            _buildInfoCard(
              icon: const Icon(LucideIcons.timer,
                  color: Color(0xFFED64A6), size: 28),
              label: 'Jam Penjemputan',
              value: _jamJemput != null
                  ? '${FormatHelper.jamApi(_jamJemput!)} WIB'
                  : 'Pilih jam penjemputan',
              isPlaceholder: _jamJemput == null,
              trailing: _ubahText(_jamJemput == null ? 'Pilih' : 'Ubah'),
              onTap: _pilihJam,
            ),

            const SizedBox(height: 28),

            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Harga paket ${widget.city.cityName}',
                      textAlign: TextAlign.right,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      FormatHelper.rupiah(widget.city.price),
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0077CC),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '(Kendaraan besar ada tambahan biaya)',
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.right,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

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

  // BARU: AREA - kartu pilihan area layanan penjemputan
  Widget _buildAreaCard() {
    final selected = _areaList
        .where((area) => area['value'] == _areaJemput)
        .toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.map_outlined,
                  color: Color(0xFF0077CC), size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Area Penjemputan',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4A5568),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pilih area layanan penjemputan',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < _areaList.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _buildAreaOption(_areaList[i])),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  selected.isNotEmpty
                      ? 'Cakupan: ${selected.first['detail']}. '
                          'Penjemputan di luar area ini belum dapat '
                          'kami layani.'
                      : 'Layanan penjemputan hanya tersedia di Malang '
                          'Raya dan Surabaya Raya.',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    height: 1.4,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // BARU: AREA - satu pilihan area
  Widget _buildAreaOption(Map<String, String> area) {
    final isSelected = _areaJemput == area['value'];

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _areaJemput = area['value']),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE8F1FA) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0077CC)
                : Colors.grey.shade300,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Text(
          area['label'] ?? '',
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? const Color(0xFF0077CC)
                : const Color(0xFF4A5568),
          ),
        ),
      ),
    );
  }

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
                _jamJemput != null ? FormatHelper.jamApi(_jamJemput!) : '--:--',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _jamJemput != null
                      ? const Color(0xFF4A5568)
                      : Colors.grey.shade500,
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
                    _tanggalJemput != null
                        ? FormatHelper.tanggal(_tanggalJemput!)
                        : 'Pilih tanggal',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: _tanggalJemput != null
                          ? const Color(0xFF4A5568)
                          : Colors.grey.shade500,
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

  Widget _ubahText(String text) {
    return Text(
      text,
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
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool isPlaceholder = false,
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
                      fontSize: isPlaceholder ? 13 : 14,
                      fontWeight:
                          isPlaceholder ? FontWeight.normal : FontWeight.w600,
                      color:
                          isPlaceholder ? Colors.grey.shade400 : Colors.black,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle,
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          color: Colors.grey.shade600,
                        ),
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
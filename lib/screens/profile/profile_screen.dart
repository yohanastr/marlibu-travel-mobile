import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/profile_summary_model.dart';
import '../../services/booking_history_service.dart';
import '../../services/customer_service.dart';

const _blue = Color(0xFF0077CC);
const _orange = Color(0xFFFF852D);
const _softBlue = Color(0xFFEBF3FC);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final CustomerService _service = CustomerService();
  final BookingHistoryService _bookingService = BookingHistoryService();

  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  // Statistik & riwayat dari backend
  ProfileSummary? _summary;
  int _fallbackTotalTrips = 0;
  int _fallbackPrivateTrips = 0;
  List<TripHistoryItem> _fallbackHistory = [];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Ambil profil + ringkasan perjalanan dari backend
  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final results = await Future.wait([
      _service.getProfile(),
      _service.getSummary(),
    ]);

    if (!mounted) return;

    final profileResult = results[0];
    final summaryResult = results[1];

    if (profileResult['success'] == true) {
      final profile = profileResult['profile'];
      _nameController.text = profile.name;
      _emailController.text = profile.email;
      _phoneController.text = profile.phone;

      // Jika summary gagal, profil tetap tampil (statistik 0, riwayat kosong)
      _summary = summaryResult['success'] == true
          ? summaryResult['summary'] as ProfileSummary
          : null;

      // Fallback dari BookingHistoryService jika totalTrips / privateTrips masih 0
      final needsFallback = (_summary == null) ||
          (_summary!.totalTrips == 0 && _summary!.privateTrips == 0);

      if (needsFallback) {
        try {
          final bookings = await _bookingService.getMyBookings();
          if (!mounted) return;

          final activeBookings = bookings.where((b) {
            final st = (b['booking_status'] ?? b['status'] ?? '')
                .toString()
                .toLowerCase();
            return !['cancel', 'batal', 'expire', 'refund'].any(st.contains);
          }).toList();

          _fallbackTotalTrips = activeBookings.length;
          _fallbackPrivateTrips = activeBookings.where((b) {
            final type = (b['booking_type'] ?? b['layanan'] ?? '')
                .toString()
                .toLowerCase();
            return type.contains('private');
          }).length;

          _fallbackHistory = bookings
              .map((b) => TripHistoryItem.fromJson(Map<String, dynamic>.from(b)))
              .toList();
        } catch (_) {
          _fallbackTotalTrips = 0;
          _fallbackPrivateTrips = 0;
          _fallbackHistory = [];
        }
      } else {
        _fallbackTotalTrips = 0;
        _fallbackPrivateTrips = 0;
        _fallbackHistory = [];
      }

      setState(() => _isLoading = false);
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage =
            profileResult['message']?.toString() ?? 'Gagal memuat profil';
      });
    }
  }

  int get _displayTotalTrips {
    final fromSummary = _summary?.totalTrips ?? 0;
    return fromSummary > 0 ? fromSummary : _fallbackTotalTrips;
  }

  int get _displayPrivateTrips {
    final fromSummary = _summary?.privateTrips ?? 0;
    return fromSummary > 0 ? fromSummary : _fallbackPrivateTrips;
  }

  List<TripHistoryItem> get _displayHistory {
    final fromSummary = _summary?.history ?? [];
    return fromSummary.isNotEmpty ? fromSummary : _fallbackHistory;
  }

  // Simpan perubahan ke backend
  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showSnackBar('Nama lengkap wajib diisi');
      return;
    }

    setState(() => _isSaving = true);

    final result = await _service.updateProfile(
      name: name,
      phone: _phoneController.text.trim(),
    );

    if (!mounted) return;

    setState(() => _isSaving = false);

    if (result['success'] == true) {
      final profile = result['profile'];
      _nameController.text = profile.name;
      _phoneController.text = profile.phone;

      setState(() => _isEditing = false);
      _showSuccessPopup();
    } else {
      _showSnackBar(result['message']?.toString() ?? 'Gagal menyimpan profil');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
        ),
        backgroundColor: _blue,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showSuccessPopup() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _softBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: _blue,
                  size: 34,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Berhasil Disimpan',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _blue,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Perubahan informasi pribadi Anda telah berhasil disimpan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  height: 1.45,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 38,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shadowColor: _orange.withOpacity(0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'OK',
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
    );
  }

  // Tampilan saat gagal memuat profil
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(
                color: _softBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 34,
                color: _orange,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Gagal memuat profil',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 38,
              child: ElevatedButton(
                onPressed: _loadProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: _orange.withOpacity(0.35),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Coba Lagi',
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
    );
  }

  // Tampilan daftar riwayat (atau pesan kosong)
  List<Widget> _buildHistoryList() {
    final history = _displayHistory;

    if (history.isEmpty) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
          decoration: BoxDecoration(
            color: _softBlue,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              'Belum ada riwayat perjalanan',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ),
      ];
    }

    return history
        .map(
          (item) => _buildHistoryItem(
            from: item.originCity,
            to: item.destinationCity,
            date: item.formattedDate,
            status: item.statusLabel,
            statusColor: _statusColor(item.status),
          ),
        )
        .toList();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return _blue;
      case 'confirmed':
        return const Color(0xFF2E9E5B);
      case 'pending':
        return _orange;
      case 'cancelled':
      case 'refunded':
        return const Color(0xFFD64545);
      default:
        return Colors.grey.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: _blue)),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(child: _buildErrorState()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // 1. Bagian Header Atas
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 32.0, bottom: 22.0),
                child: Column(
                  children: [
                    Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        color: _softBlue,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.14),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 42,
                        color: _blue,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _nameController.text,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      _emailController.text,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _softBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Aktif',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Area Latar Biru Lembut Full Mentok Kanan-Kiri & Bawah
            SliverFillRemaining(
              hasScrollBody: false,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    top: 38,
                    left: -2,
                    right: -2,
                    bottom: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: _softBlue,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                      ),
                    ),
                  ),

                  // Konten Card di Dalam Area Biru
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 96, 20, 32),
                    child: Column(
                      children: [
                        // 3. Card Informasi Pribadi
                        _card(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Informasi Pribadi',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: _blue,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _isSaving
                                        ? null
                                        : () {
                                            if (_isEditing) {
                                              _saveProfile();
                                            } else {
                                              setState(() {
                                                _isEditing = true;
                                              });
                                            }
                                          },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _isEditing ? _blue : _orange,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: [
                                          BoxShadow(
                                            color: (_isEditing
                                                    ? _blue
                                                    : _orange)
                                                .withOpacity(0.30),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        _isSaving
                                            ? 'Menyimpan...'
                                            : (_isEditing ? 'Simpan' : 'Edit'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _buildProfileField(
                                label: 'Nama Lengkap',
                                controller: _nameController,
                                enabled: _isEditing,
                              ),
                              const SizedBox(height: 12),
                              // Email tidak bisa diubah (dipakai untuk login)
                              _buildProfileField(
                                label: 'Email',
                                controller: _emailController,
                                enabled: false,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              const SizedBox(height: 12),
                              _buildProfileField(
                                label: 'Nomor HP',
                                controller: _phoneController,
                                enabled: _isEditing,
                                keyboardType: TextInputType.phone,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // 4. Card Riwayat Perjalanan (data asli akun)
                        _card(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Riwayat Perjalanan',
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: _blue,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ..._buildHistoryList(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 5. Kartu Statistik Melayang Senada dengan Card Home
                  Positioned(
                    top: 0,
                    child: Container(
                      width: 276,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 18,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildStatColumn(
                              count: '$_displayTotalTrips',
                              label: 'Perjalanan',
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 42,
                            color: Colors.grey.shade200,
                          ),
                          Expanded(
                            child: _buildStatColumn(
                              count: '$_displayPrivateTrips',
                              label: 'Privat Trip',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.16),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: child,
      );

  Widget _buildStatColumn({required String count, required String label}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          count,
          style: GoogleFonts.poppins(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: _blue,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4.0),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: _softBlue,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.10),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: keyboardType,
            onChanged: (_) => setState(() {}),
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: enabled ? Colors.black87 : Colors.grey.shade700,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              disabledBorder: InputBorder.none,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: _blue,
                  width: 1.2,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: _orange,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem({
    required String from,
    required String to,
    required String date,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10.0),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 11.0),
      decoration: BoxDecoration(
        color: _softBlue,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        from,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6.0),
                      child: Icon(
                        Icons.arrow_right_alt_rounded,
                        size: 18,
                        color: _orange,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        to,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
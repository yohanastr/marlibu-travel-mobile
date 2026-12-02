import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'private_trip_screen.dart';
import '../booking/cari_travel_screen.dart';
import '../history/riwayat_booking_screen.dart';
import '../profile/pengaturan_screen.dart';
import '../../providers/notification_provider.dart';
import '../../services/notification_service.dart';

typedef NotifikasiItem = Map<String, dynamic>;

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  // Palet warna, disamakan dengan HomeScreen
  static const Color _biru = Color(0xFF0077CC);
  static const Color _biruMuda = Color(0xFFEBF3FC);
  static const Color _oranye = Color(0xFFFF852D);

  final _service = NotificationService();

  String _selectedKategori = 'Semua';
  bool _isLoading = true;
  String? _errorMessage;
  List<NotifikasiItem> _daftarNotifikasi = [];

  final List<String> _kategoriTabs = [
    'Semua',
    'Promo',
    'Informasi',
    'Sistem',
  ];

  @override
  void initState() {
    super.initState();
    _muatNotifikasi();
  }

  Future<void> _muatNotifikasi({bool tampilkanLoading = true}) async {
    if (tampilkanLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final result = await _service.getNotifications();
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _daftarNotifikasi =
            List<NotifikasiItem>.from(result['items'] as List);
        _errorMessage = null;
      } else {
        _errorMessage = result['message']?.toString() ?? 'Gagal memuat notifikasi';
      }
    });
  }

  bool _sudahDibaca(NotifikasiItem item) {
    final v = item['is_read'];
    return v == 1 || v == true || v == '1';
  }

  int get _jumlahBelumDibaca =>
      _daftarNotifikasi.where((e) => !_sudahDibaca(e)).length;

  Future<void> _tandaiSemuaDibaca() async {
    setState(() {
      for (final item in _daftarNotifikasi) {
        item['is_read'] = 1;
      }
    });
    context.read<NotificationProvider>().onAllMarkedRead();
    await _service.markAllAsRead();
  }

  Future<void> _onTapNotifikasi(NotifikasiItem item) async {
    if (!_sudahDibaca(item)) {
      setState(() => item['is_read'] = 1);
      context.read<NotificationProvider>().onMarkedRead();
      final id = int.tryParse('${item['id']}');
      if (id != null) _service.markAsRead(id);
    }

    final aksi = item['action']?.toString() ?? '';
    if (aksi.isNotEmpty) {
      _handleAksiNotifikasi(context, aksi);
    }
  }

  void _handleAksiNotifikasi(BuildContext context, String aksi) {
    switch (aksi) {
      case 'Pesan Tiket':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CariTravelScreen()),
        );
        break;
      case 'Lihat detail':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RiwayatBookingScreen()),
        );
        break;
      case 'Beli tiket':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PrivateTripScreen()),
        );
        break;
      case 'Pengaturan':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PengaturanScreen()),
        );
        break;
      default:
        break;
    }
  }

  String _waktuRelatif(dynamic raw) {
    final dt = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (dt == null) return '';

    final selisih = DateTime.now().difference(dt);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inMinutes < 60) return '${selisih.inMinutes} menit lalu';
    if (selisih.inHours < 24) return '${selisih.inHours} jam lalu';
    if (selisih.inDays < 7) return '${selisih.inDays} hari lalu';

    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d/$m/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final List<NotifikasiItem> filteredList = _selectedKategori == 'Semua'
        ? _daftarNotifikasi
        : _daftarNotifikasi
            .where((item) => item['category'] == _selectedKategori)
            .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER "< Notifikasi" + Subjudul + Tandai semua dibaca
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 12, 14),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifikasi',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Jangan lewatkan info tentang liburanmu',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_jumlahBelumDibaca > 0)
                    TextButton(
                      onPressed: _tandaiSemuaDibaca,
                      child: Text(
                        'Tandai dibaca',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _biru,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // 2. FILTER TAB PILL (Semua, Promo, Informasi, Sistem)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: _kategoriTabs.map((tab) {
                  final bool isSelected = _selectedKategori == tab;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: tab == _kategoriTabs.last ? 0 : 8,
                      ),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedKategori = tab),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? _biru : _biruMuda,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? _biru
                                  : _biru.withValues(alpha: 0.20),
                              width: 1.0,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: _biru.withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            tab,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected ? Colors.white : _biru,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),

            // 3. ISI: loading / error / kosong / daftar
            Expanded(child: _buildIsi(filteredList)),
          ],
        ),
      ),
    );
  }

  Widget _buildIsi(List<NotifikasiItem> filteredList) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _biru, strokeWidth: 2.4),
      );
    }

    if (_errorMessage != null) {
      return RefreshIndicator(
        color: _biru,
        onRefresh: () => _muatNotifikasi(tampilkanLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
          children: [
            const Icon(Icons.wifi_off_rounded, size: 40, color: _oranye),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: _muatNotifikasi,
                child: Text(
                  'Coba lagi',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _biru,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (filteredList.isEmpty) {
      return RefreshIndicator(
        color: _biru,
        onRefresh: () => _muatNotifikasi(tampilkanLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 44,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada notifikasi',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _biru,
      onRefresh: () => _muatNotifikasi(tampilkanLoading: false),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        itemCount: filteredList.length,
        itemBuilder: (context, index) {
          return _buildNotifikasiCard(filteredList[index]);
        },
      ),
    );
  }

  // Kartu notifikasi, gaya disamakan dengan kartu promo di HomeScreen
  Widget _buildNotifikasiCard(NotifikasiItem item) {
    final bool belumDibaca = !_sudahDibaca(item);
    final String aksi = item['action']?.toString() ?? '';
    final String waktu = _waktuRelatif(item['created_at']);

    return InkWell(
      onTap: () => _onTapNotifikasi(item),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        decoration: BoxDecoration(
          color: _biruMuda,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: belumDibaca
                ? _biru.withValues(alpha: 0.45)
                : _biru.withValues(alpha: 0.20),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item['title']?.toString() ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: _biru,
                    ),
                  ),
                ),
                if (belumDibaca)
                  Container(
                    margin: const EdgeInsets.only(left: 8, top: 5),
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: _oranye,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item['message']?.toString() ?? '',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                height: 1.45,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  waktu,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: Colors.grey.shade600,
                  ),
                ),
                const Spacer(),
                if (aksi.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          aksi,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _biru,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: _biru,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'private_trip_screen.dart';
import '../booking/cari_travel_screen.dart';
import '../history/riwayat_booking_screen.dart';
import '../profile/pengaturan_screen.dart';

typedef NotifikasiItem = Map<String, String>;

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  // Palet warna, disamakan dengan HomeScreen
  static const Color _biru = Color(0xFF0077CC);
  static const Color _biruMuda = Color(0xFFEBF3FC);

  String _selectedKategori = 'Semua';

  final List<String> _kategoriTabs = [
    'Semua',
    'Promo',
    'Informasi',
    'Sistem',
  ];

  final List<NotifikasiItem> _daftarNotifikasi = [
    {
      'kategori': 'Promo',
      'judul': 'Promo Akhir Pekan! Diskon 20%',
      'pesan':
          'Gunakan kode promo WEEKEND20 untuk semua rute perjalanan reguler Jawa-Bali minggu ini!',
      'aksi': 'Pesan Tiket',
    },
    {
      'kategori': 'Informasi',
      'judul': 'Jadwal Keberangkatan Esok Hari',
      'pesan':
          'Yogyakarta dijadwalkan besok pukul 09:00 WIB. Pastikan hadir 15 menit sebelum keberangkatan.',
      'aksi': 'Lihat detail',
    },
    {
      'kategori': 'Sistem',
      'judul': 'Keamanan Akun Ditingkatkan',
      'pesan':
          'Kami telah memperbarui sistem keamanan aplikasi. Kamu kini bisa mengaktifkan login biometrik di Pengaturan.',
      'aksi': 'Pengaturan',
    },
    {
      'kategori': 'Promo',
      'judul': 'Paket Private Trip Nusa Penida Spesial',
      'pesan':
          'Dapatkan cashback hingga Rp 200.000 untuk pemesanan paket liburan kustom Nusa Penida.',
      'aksi': 'Beli tiket',
    },
  ];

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

  @override
  Widget build(BuildContext context) {
    final List<NotifikasiItem> filteredList = _selectedKategori == 'Semua'
        ? _daftarNotifikasi
        : _daftarNotifikasi
            .where((item) => item['kategori'] == _selectedKategori)
            .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER "< Notifikasi" + Subjudul
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 20, 14),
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
                                  : _biru.withOpacity(0.20),
                              width: 1.0,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: _biru.withOpacity(0.25),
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

            // 3. DAFTAR KARTU NOTIFIKASI
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                itemCount: filteredList.length,
                itemBuilder: (context, index) {
                  final item = filteredList[index];
                  return _buildNotifikasiCard(context, item);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Kartu notifikasi, gaya disamakan dengan kartu promo di HomeScreen
  Widget _buildNotifikasiCard(BuildContext context, NotifikasiItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: _biruMuda,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _biru.withOpacity(0.20),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item['judul']!,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: _biru,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item['pesan']!,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              height: 1.45,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => _handleAksiNotifikasi(context, item['aksi']!),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item['aksi']!,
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
            ),
          ),
        ],
      ),
    );
  }
}
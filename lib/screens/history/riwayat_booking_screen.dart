import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'detail_riwayat_screen.dart';

typedef RiwayatBookingItem = Map<String, String>;

class RiwayatBookingScreen extends StatefulWidget {
  const RiwayatBookingScreen({super.key});

  @override
  State<RiwayatBookingScreen> createState() => _RiwayatBookingScreenState();
}

class _RiwayatBookingScreenState extends State<RiwayatBookingScreen> {
  String _selectedFilter = 'Semua';

  final List<String> _filterTabs = [
    'Semua',
    'Aktif /\nMendatang',
    'Selesai',
    'Dibatalkan',
  ];

  final List<RiwayatBookingItem> _daftarRiwayat = [
    {
      'layanan': 'Reguler Travel',
      'status': 'Mendatang',
      'asal': 'Jakarta',
      'jamBerangkat': '06:00',
      'tujuan': 'Yogyakarta',
      'jamTiba': '14:00',
      'tanggal': '12 Sep 2026',
      'kode': 'JNT-K8K9L2',
      'harga': 'Rp. 375.000',
      'penumpang': '2 Penumpang (Kursi 3, 4)',
      'armada': 'Toyota Hiace Commuter',
      'metodeBayar': 'Transfer Bank BCA',
    },
    {
      'layanan': 'Private Trip',
      'status': 'Selesai',
      'asal': 'Surabaya',
      'jamBerangkat': '08:00',
      'tujuan': 'Bali',
      'jamTiba': '20:00',
      'tanggal': '2 Sep 2026',
      'kode': 'JNT-B3M1P8',
      'harga': 'Rp. 3.200.000',
      'penumpang': '4 Penumpang (1 Unit Mobil)',
      'armada': 'Toyota Innova Reborn',
      'metodeBayar': 'DANA E-Wallet',
    },
    {
      'layanan': 'Reguler Travel',
      'status': 'Selesai',
      'asal': 'Jakarta',
      'jamBerangkat': '08:00',
      'tujuan': 'Bandung',
      'jamTiba': '12:00',
      'tanggal': '15 Agu 2026',
      'kode': 'JNT-C9A2V4',
      'harga': 'Rp. 180.000',
      'penumpang': '1 Penumpang (Kursi 2)',
      'armada': 'Toyota Hiace Premio',
      'metodeBayar': 'Transfer Bank Mandiri',
    },
    {
      'layanan': 'Reguler Travel',
      'status': 'Dibatalkan',
      'asal': 'Jakarta',
      'jamBerangkat': '07:30',
      'tujuan': 'Semarang',
      'jamTiba': '13:30',
      'tanggal': '20 Jul 2026',
      'kode': 'JNT-R5F7D1',
      'harga': 'Rp. 190.000',
      'penumpang': '1 Penumpang (Kursi 5)',
      'armada': 'Toyota Hiace Commuter',
      'metodeBayar': 'DANA E-Wallet',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final List<RiwayatBookingItem> filteredList = _daftarRiwayat.where((item) {
      if (_selectedFilter == 'Semua') return true;
      if (_selectedFilter.contains('Mendatang')) {
        return item['status'] == 'Mendatang';
      }
      return item['status'] == _selectedFilter;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER "< Riwayat Pesanan" (Disamakan dengan gaya HomeScreen)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 20, 12),
              child: InkWell(
                onTap: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Colors.black87,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Riwayat Pesanan',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. FILTER TAB PILL (Semua, Aktif/Mendatang, Selesai, Dibatalkan)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: _filterTabs.map((tab) {
                  final bool isSelected = _selectedFilter == tab;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: tab == _filterTabs.last ? 0 : 8,
                      ),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedFilter = tab),
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF0077CC)
                                : const Color(0xFFEBF3FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF0077CC)
                                  : const Color(0xFF0077CC).withOpacity(0.20),
                              width: 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isSelected
                                    ? const Color(0xFF0077CC).withOpacity(0.25)
                                    : Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            tab,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              height: 1.15,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // 3. DAFTAR KARTU RIWAYAT PESANAN
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: filteredList.length,
                itemBuilder: (context, index) {
                  final item = filteredList[index];
                  return _buildRiwayatCard(context, item);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiwayatCard(BuildContext context, RiwayatBookingItem item) {
    final String status = item['status']!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade400, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Baris 1: Jenis Layanan & Badge Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item['layanan']!,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0077CC),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: status == 'Dibatalkan'
                      ? Colors.grey.shade600
                      : const Color(0xFF0077CC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  status,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Baris 2: Rute Asal --- [Ikon Mobil] --- Rute Tujuan
          Row(
            children: [
              // Kiri: Kota Asal & Jam Berangkat
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['asal']!,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    item['jamBerangkat']!,
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),

              // Tengah: Titik Biru - Garis - Mobil - Garis - Titik Oranye
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0077CC),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 1.5,
                          color: Colors.grey.shade300,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(
                          LucideIcons.car,
                          size: 18,
                          color: Color(0xFF0077CC),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 1.5,
                          color: Colors.grey.shade300,
                        ),
                      ),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF852D),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Kanan: Kota Tujuan & Jam Tiba
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item['tujuan']!,
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    item['jamTiba']!,
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Divider(height: 20, color: Colors.grey.shade300),

          // Baris 3: Tanggal & Kode Booking (Kiri) + Harga & Lihat Tiket > (Kanan)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: Colors.grey.shade700,
                      ),
                      children: [
                        const TextSpan(text: 'Tanggal: '),
                        TextSpan(
                          text: item['tanggal']!,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: Colors.grey.shade700,
                      ),
                      children: [
                        const TextSpan(text: 'Kode: '),
                        TextSpan(
                          text: item['kode']!,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item['harga']!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetailRiwayatScreen(booking: item),
                        ),
                      );
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lihat Tiket',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFFF852D),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: Color(0xFFFF852D),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
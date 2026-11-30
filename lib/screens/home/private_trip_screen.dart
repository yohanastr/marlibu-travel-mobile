import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pilih_unit_screen.dart';

typedef PaketWisataItem = Map<String, dynamic>;

class PrivateTripScreen extends StatefulWidget {
  const PrivateTripScreen({super.key});

  @override
  State<PrivateTripScreen> createState() => _PrivateTripScreenState();
}

class _PrivateTripScreenState extends State<PrivateTripScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<PaketWisataItem> _paketWisata = [
    {
      'judul': 'YOGYAKARTA',
      'namaKota': 'Yogyakarta',
      'harga': 'Rp. 1.200.000',
      'satuan': '/org',
      'imageUrl':
          'https://images.unsplash.com/photo-1584810359583-96fc3448beaa?auto=format&fit=crop&w=800&q=80',
      'destinasi': ['Borobudur', 'Malioboro', 'Prambanan', 'Kraton'],
      'fasilitas': ['Transport', 'Hotel', 'Makan 2 kali', 'Guide'],
    },
    {
      'judul': 'BALI',
      'namaKota': 'Bali',
      'harga': 'Rp. 2.800.000',
      'satuan': '/org',
      'imageUrl':
          'https://images.unsplash.com/photo-1537996194471-e657df975ab4?auto=format&fit=crop&w=800&q=80',
      'destinasi': ['Pantai Kuta', 'Uluwatu', 'Tanah Lot', 'Bedugul'],
      'fasilitas': ['Transport', 'Hotel', 'Makan 2 kali', 'Guide'],
    },
    {
      'judul': 'BROMO',
      'namaKota': 'Bromo',
      'harga': 'Rp. 450.000',
      'satuan': '/org',
      'imageUrl':
          'https://images.unsplash.com/photo-1588668214407-6ea9a6d8c272?auto=format&fit=crop&w=800&q=80',
      'destinasi': ['Penanjakan 1', 'Kawah Bromo', 'Pasir Berbisik', 'Savana'],
      'fasilitas': ['Transport', 'Jeep 4x4', 'Makan 1 kali', 'Guide'],
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<PaketWisataItem> filteredPaket = _paketWisata.where((item) {
      final judul = item['judul'].toString().toLowerCase();
      return judul.contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header "< Privat Trip" (Disamakan dengan gaya HomeScreen)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 20, 10),
              child: InkWell(
                onTap: () => Navigator.pop(context),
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
                        'Private Trip',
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

            // Search Bar (Disamakan dengan input #EBF3FC + border grey.shade400 di HomeScreen)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF3FC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade400, width: 1.0),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari destinasi wisata...',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: Colors.grey.shade600,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: Colors.grey.shade700,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Daftar Kartu Destinasi (YOGYAKARTA, BALI, BROMO)
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: filteredPaket.length,
                itemBuilder: (context, index) {
                  final paket = filteredPaket[index];
                  return _buildDestinasiCard(context, paket);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestinasiCard(
    BuildContext context,
    PaketWisataItem paket,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          paket['judul'],
          style: GoogleFonts.poppins(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0077CC),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailPrivateTripScreen(paket: paket),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 18),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Gambar Wisata
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(17),
                  ),
                  child: Image.network(
                    paket['imageUrl'],
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 120,
                      color: const Color(0xFFEBF3FC),
                      child: const Center(
                        child: Icon(
                          Icons.landscape_rounded,
                          size: 40,
                          color: Color(0xFF0077CC),
                        ),
                      ),
                    ),
                  ),
                ),

                // Bagian Bawah Kartu (Harga & Tombol Detail ->)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: paket['harga'],
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            TextSpan(
                              text: paket['satuan'],
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0077CC),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Detail',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// LAYAR 2: DETAIL PRIVATE TRIP (Disamakan dengan Style & Warna HomeScreen)
// ============================================================================
class DetailPrivateTripScreen extends StatefulWidget {
  final PaketWisataItem paket;

  const DetailPrivateTripScreen({super.key, required this.paket});

  @override
  State<DetailPrivateTripScreen> createState() =>
      _DetailPrivateTripScreenState();
}

class _DetailPrivateTripScreenState extends State<DetailPrivateTripScreen> {
  final Set<String> _destinasiDipilih = {};

  @override
  Widget build(BuildContext context) {
    final List<String> destinasiList =
        List<String>.from(widget.paket['destinasi']);
    final List<String> fasilitasList =
        List<String>.from(widget.paket['fasilitas']);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Hero Header + Nama Kota + Tombol Back
            Stack(
              children: [
                Image.network(
                  widget.paket['imageUrl'],
                  height: 210,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 210,
                    color: const Color(0xFF0077CC),
                  ),
                ),
                Container(
                  height: 210,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black26,
                        Colors.transparent,
                        Colors.black54,
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 38,
                  left: 16,
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withOpacity(0.9),
                    radius: 18,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: Colors.black87,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 14,
                  left: 20,
                  child: Text(
                    widget.paket['namaKota'],
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card 1: Destinasi wisata (Grid 2x2 Bisa Diklik)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.grey.shade400,
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Destinasi Wisata',
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0077CC),
                              ),
                            ),
                            if (_destinasiDipilih.isNotEmpty)
                              Text(
                                '${_destinasiDipilih.length} dipilih',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFFFF852D),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: destinasiList.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 12,
                            childAspectRatio: 3.1,
                          ),
                          itemBuilder: (context, index) {
                            final namaTempat = destinasiList[index];
                            final isSelected =
                                _destinasiDipilih.contains(namaTempat);

                            return Material(
                              color: isSelected
                                  ? const Color(0xFFFF852D)
                                  : const Color(0xFF0077CC),
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  setState(() {
                                    if (isSelected) {
                                      _destinasiDipilih.remove(namaTempat);
                                    } else {
                                      _destinasiDipilih.add(namaTempat);
                                    }
                                  });
                                },
                                child: Center(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (isSelected) ...[
                                        const Icon(
                                          Icons.check_circle,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Text(
                                        namaTempat,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card 2: SUDAH TERMASUK (Checklist Fasilitas)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF3FC),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF0077CC).withOpacity(0.20),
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
                          'Sudah Termasuk',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0077CC),
                          ),
                        ),
                        const Divider(height: 18, color: Colors.black12),
                        ...fasilitasList.map((fasilitas) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: Color(0xFF0077CC),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  fasilitas,
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Harga Rata Kanan + Garis Bawah Tipis
                  Align(
                    alignment: Alignment.centerRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.only(bottom: 2),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Color(0xFF0077CC),
                                width: 1.5,
                              ),
                            ),
                          ),
                          child: Text(
                            widget.paket['harga'],
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0077CC),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Harga per orang',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Tombol Oranye "Pilih Unit Kendaraan ->" (Disamakan dengan tombol Cari Keberangkatan di HomeScreen)
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () {
                        final int hargaAngka = int.tryParse(
                              widget.paket['harga']
                                  .toString()
                                  .replaceAll(RegExp(r'[^0-9]'), ''),
                            ) ??
                            1200000;

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PilihUnitScreen(
                              namaKota: widget.paket['namaKota'],
                              hargaPaketText: widget.paket['harga'],
                              hargaPaketAngka: hargaAngka,
                              destinasiDipilih: _destinasiDipilih.toList(),
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF852D),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor:
                            const Color(0xFFFF852D).withOpacity(0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Pilih Unit Kendaraan',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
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
}
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/private_trip_model.dart';
import '../../services/private_trip_service.dart';
import '../../utils/format_helper.dart';
import 'titik_jemput_private_trip_screen.dart';

// ============================================================================
// DEKORASI CARD
// ============================================================================
BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.10),
        spreadRadius: 1,
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

// ============================================================================
// LAYAR 1: DAFTAR KOTA PRIVATE TRIP
// ============================================================================
class PrivateTripScreen extends StatefulWidget {
  const PrivateTripScreen({super.key});

  @override
  State<PrivateTripScreen> createState() =>
      _PrivateTripScreenState();
}

class _PrivateTripScreenState extends State<PrivateTripScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final PrivateTripService _service = PrivateTripService();

  String _searchQuery = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<PrivateTripCity> _cities = [];

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final cities = await _service.getCities();

      if (!mounted) return;

      setState(() {
        _cities = cities;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  // BARU: AREA - banner informasi area layanan penjemputan
  Widget _buildAreaInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F1FA),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0077CC).withOpacity(0.12),
            spreadRadius: 1,
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0077CC).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: Color(0xFF0077CC),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Area Layanan Penjemputan',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0077CC),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Melayani penjemputan di area Malang dan '
                  'Surabaya. '
                  'Penjemputan di luar area tersebut belum tersedia.',
                  textAlign: TextAlign.justify,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    height: 1.5,
                    color: const Color(0xFF4A5568),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _cities.where((city) {
      return city.cityName
          .toLowerCase()
          .contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==========================================================
            // HEADER PRIVATE TRIP
            // ==========================================================
            Padding(
              padding: const EdgeInsets.fromLTRB(
                14,
                10,
                20,
                10,
              ),
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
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

            // ==========================================================
            // SEARCH BAR (PUTIH, TANPA GARIS PINGGIR, DENGAN SHADING)
            // ==========================================================
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.07),
                      blurRadius: 14,
                      spreadRadius: 1,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  textAlignVertical: TextAlignVertical.center,
                  onChanged: (val) {
                    setState(() => _searchQuery = val);
                  },
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari kota wisata...',
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w400,
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(left: 14, right: 8),
                      child: Icon(
                        Icons.search_rounded,
                        size: 19,
                        color: Color(0xFF0077CC),
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 38,
                      minHeight: 38,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.only(
                      bottom: 2,
                      right: 14,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ==========================================================
            // BARU: AREA - BANNER AREA LAYANAN PENJEMPUTAN
            // ==========================================================
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              child: _buildAreaInfoBanner(),
            ),

            const SizedBox(height: 14),

            // ==========================================================
            // BODY
            // ==========================================================
            Expanded(
              child: _buildBody(filtered),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(List<PrivateTripCity> filtered) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF0077CC),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: Colors.grey.shade600,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadCities,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0077CC),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Coba Lagi',
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadCities,
        color: const Color(0xFF0077CC),
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Text(
                _cities.isEmpty
                    ? 'Belum ada kota privat trip yang tersedia.'
                    : 'Kota tidak ditemukan.',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCities,
      color: const Color(0xFF0077CC),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return _buildCityCard(filtered[index]);
        },
      ),
    );
  }

  Widget _buildCityCard(PrivateTripCity city) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          city.cityName.toUpperCase(),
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
                builder: (_) =>
                    DetailPrivateTripScreen(city: city),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 18),
            decoration: _cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: _cityImage(city.imageUrl, 120),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: FormatHelper.rupiah(
                                  city.price,
                                ),
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              TextSpan(
                                text: '/paket · ${city.durasiLabel}',
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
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
// GAMBAR KOTA
// ============================================================================
Widget _cityImage(String? url, double height) {
  final placeholder = Container(
    height: height,
    width: double.infinity,
    color: const Color(0xFFEBF3FC),
    child: const Center(
      child: Icon(
        Icons.landscape_rounded,
        size: 40,
        color: Color(0xFF0077CC),
      ),
    ),
  );

  if (url == null || url.isEmpty) return placeholder;

  return Image.network(
    url,
    height: height,
    width: double.infinity,
    fit: BoxFit.cover,
    errorBuilder: (context, error, stackTrace) =>
        placeholder,
  );
}

// ============================================================================
// LAYAR 2: DETAIL KOTA
// ============================================================================
class DetailPrivateTripScreen extends StatelessWidget {
  final PrivateTripCity city;

  const DetailPrivateTripScreen({
    super.key,
    required this.city,
  });

  @override
  Widget build(BuildContext context) {
    final facilities = city.facilities.isEmpty
        ? const ['Transportasi', 'Driver']
        : city.facilities;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HERO IMAGE
            Stack(
              children: [
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: city.imageUrl == null ||
                          city.imageUrl!.isEmpty
                      ? Container(
                          color: const Color(0xFF0077CC),
                        )
                      : Image.network(
                          city.imageUrl!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (context, error, stackTrace) {
                            return Container(
                              color: const Color(0xFF0077CC),
                            );
                          },
                        ),
                ),
                Container(
                  height: 150,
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
                    backgroundColor:
                        Colors.white.withOpacity(0.9),
                    radius: 18,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: Colors.black87,
                      ),
                      onPressed: () =>
                          Navigator.pop(context),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 20,
                  child: Text(
                    city.cityName,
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
                  // ESTIMASI DURASI
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FA),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.10),
                          spreadRadius: 1,
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: Color(0xFF0077CC),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estimasi Durasi: ${city.durasiLabel}',
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0077CC),
                                ),
                              ),
                              if (city.isMultiDay) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'Belum termasuk hotel/penginapan selama ${city.nights} malam.',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // DESTINASI WISATA
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Destinasi Wisata',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0077CC),
                          ),
                        ),
                        const Divider(
                          height: 18,
                          color: Colors.black12,
                        ),
                        if (city.destinations.isEmpty)
                          Text(
                            'Destinasi belum ditentukan.',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: Colors.grey.shade600,
                            ),
                          )
                        else
                          ...city.destinations.map((destinasi) {
                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(
                                      Icons.place_outlined,
                                      size: 16,
                                      color: Color(0xFF0077CC),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      destinasi.name,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // SUDAH TERMASUK
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fasilitas',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0077CC),
                          ),
                        ),
                        const Divider(
                          height: 18,
                          color: Colors.black12,
                        ),
                        ...facilities.map((fasilitas) {
                          return Padding(
                            padding:
                                const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: Color(0xFF0077CC),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    fasilitas,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      color: Colors.black87,
                                    ),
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

                  // HARGA & LABEL HARGA PER PAKET DI BAWAHNYA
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
                            FormatHelper.rupiah(city.price),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0077CC),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Harga per paket',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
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
      ),

      // TOMBOL SEDIKIT TERANGKAT DARI TEPI BAWAH
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        TitikJemputPrivateTripScreen(
                      city: city,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF8A3D),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'Lanjut ke Data Pemesanan',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
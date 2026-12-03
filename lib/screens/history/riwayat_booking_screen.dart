import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'detail_riwayat_screen.dart';
import '../../services/booking_history_service.dart';

typedef RiwayatBookingItem = Map<String, String>;

const _blue = Color(0xFF0077CC);
const _orange = Color(0xFFFF852D);
const _softBlue = Color(0xFFEBF3FC);

class RiwayatBookingScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const RiwayatBookingScreen({super.key, this.onBackToHome});

  @override
  State<RiwayatBookingScreen> createState() => _RiwayatBookingScreenState();
}

class _RiwayatBookingScreenState extends State<RiwayatBookingScreen> {
  final BookingHistoryService _service = BookingHistoryService();
  final List<String> _filterTabs = [
    'Semua',
    'Aktif /\nMendatang',
    'Selesai',
    'Dibatalkan',
  ];

  String _selectedFilter = 'Semua';
  List<RiwayatBookingItem> _daftarRiwayat = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRiwayat();
  }

  Future<void> _loadRiwayat() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final hasil = await _service.getMyBookings();
      final items = hasil.map(_mapToItem).toList();
      if (!mounted) return;
      setState(() {
        _daftarRiwayat = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  // Mapping field backend -> data yang dipakai halaman
  RiwayatBookingItem _mapToItem(Map<String, dynamic> json) {
    String get(String key, [String fallback = '-']) {
      final v = json[key]?.toString().trim() ?? '';
      return v.isEmpty ? fallback : json[key].toString();
    }

    final departure = get('departure_datetime');
    final isPrivate = get('booking_type').toLowerCase().contains('private');

    return {
      'layanan': isPrivate ? 'Private Trip' : 'Reguler Travel',
      'status': _normalizeStatus(get('booking_status', '')),
      'asal': get('origin_city'),
      'jamBerangkat': _formatJam(departure),
      'tujuan': get('destination_city'),
      'jamTiba': _formatJam(get('arrival_datetime')),
      'tanggal': _formatTanggal(departure),
      'kode': get('booking_code'),
      'harga': _formatHarga(get('total_amount', '0')),
      'penumpang': '${get('passenger_count', '0')} Penumpang',
      'armada': get('vehicle_name'),
      'metodeBayar': get('payment_method'),
    };
  }

  String _normalizeStatus(String raw) {
    final s = raw.toLowerCase().trim();
    if (['cancel', 'batal', 'expire'].any(s.contains)) return 'Dibatalkan';
    if (['complete', 'selesai', 'done'].any(s.contains)) return 'Selesai';
    return 'Mendatang';
  }

  String _formatJam(String raw) {
    final d = DateTime.tryParse(raw);
    if (d != null) {
      return '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
    }
    final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
    return m != null ? '${m.group(1)!.padLeft(2, '0')}:${m.group(2)}' : raw;
  }

  String _formatTanggal(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final t = d.isUtc ? d.toLocal() : d;
    return '${t.day} ${bulan[t.month - 1]} ${t.year}';
  }

  String _formatHarga(String raw) {
    if (raw.toLowerCase().contains('rp')) return raw;
    final angka = double.tryParse(raw);
    if (angka == null) return raw;
    final titik = angka.round().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp. $titik';
  }

  void _handleBackToHome() {
    if (widget.onBackToHome != null) {
      widget.onBackToHome!();
      return;
    }

    Element? mainNavElement;
    context.visitAncestorElements((element) {
      if (element.widget.runtimeType.toString() == 'MainNavigation') {
        mainNavElement = element;
        return false;
      }
      return true;
    });

    if (mainNavElement != null) {
      Scaffold? rootScaffold;
      void findScaffold(Element el) {
        if (rootScaffold != null) return;
        if (el.widget is Scaffold) {
          rootScaffold = el.widget as Scaffold;
          return;
        }
        el.visitChildElements(findScaffold);
      }

      mainNavElement!.visitChildElements(findScaffold);

      final bottomNavWidget = rootScaffold?.bottomNavigationBar;
      if (bottomNavWidget != null) {
        Element? bottomNavElement;
        void findBottomNav(Element el) {
          if (bottomNavElement != null) return;
          if (el.widget == bottomNavWidget) {
            bottomNavElement = el;
            return;
          }
          el.visitChildElements(findBottomNav);
        }

        mainNavElement!.visitChildElements(findBottomNav);

        final navTapCallbacks = <VoidCallback>[];
        void collectNavTaps(Element el) {
          if (el.widget is GestureDetector) {
            final gd = el.widget as GestureDetector;
            if (gd.onTap != null) {
              navTapCallbacks.add(gd.onTap!);
              return;
            }
          }
          el.visitChildElements(collectNavTaps);
        }

        bottomNavElement?.visitChildElements(collectNavTaps);

        if (navTapCallbacks.length > 1) {
          navTapCallbacks[1]();
          return;
        }
      }
    }

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else if (Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _daftarRiwayat.where((item) {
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
            _buildHeader(),
            _buildFilterTabs(),
            const SizedBox(height: 16),
            Expanded(child: _buildContent(filteredList)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 20, 12),
      child: InkWell(
        onTap: _handleBackToHome,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
    );
  }

  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: _filterTabs.map((tab) {
          final isSelected = _selectedFilter == tab;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: tab == _filterTabs.last ? 0 : 8),
              child: GestureDetector(
                onTap: () => setState(() => _selectedFilter = tab),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? _blue : _softBlue,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? _blue : _blue.withOpacity(0.20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSelected
                            ? _blue.withOpacity(0.25)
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
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContent(List<RiwayatBookingItem> filteredList) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _blue));
    }

    if (_errorMessage != null) {
      return _buildMessageState(
        icon: LucideIcons.wifiOff,
        title: 'Terjadi Kesalahan',
        message: _errorMessage!,
        showRetry: true,
      );
    }

    if (filteredList.isEmpty) {
      final semua = _selectedFilter == 'Semua';
      return _buildMessageState(
        icon: LucideIcons.ticket,
        title: semua ? 'Belum Ada Pesanan' : 'Tidak Ada Pesanan',
        message: semua
            ? 'Riwayat pesananmu akan muncul di sini\nsetelah kamu melakukan booking.'
            : 'Belum ada pesanan pada kategori ini.',
      );
    }

    return RefreshIndicator(
      color: _blue,
      onRefresh: _loadRiwayat,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filteredList.length,
        itemBuilder: (context, i) => _buildRiwayatCard(context, filteredList[i]),
      ),
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required String title,
    required String message,
    bool showRetry = false,
  }) {
    return RefreshIndicator(
      color: _blue,
      onRefresh: _loadRiwayat,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
              minWidth: constraints.maxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: _softBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 32, color: _blue),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  if (showRetry) ...[
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadRiwayat,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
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
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Helper kecil untuk kartu ----------

  Widget _cityColumn(String city, String time, CrossAxisAlignment align) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          city,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Text(
          time,
          style: GoogleFonts.poppins(
            fontSize: 10.5,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _dot(Color color) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );

  Widget _line() => Expanded(
        child: Container(height: 1.5, color: Colors.grey.shade300),
      );

  Widget _labelValue(String label, String value) {
    return RichText(
      text: TextSpan(
        style: GoogleFonts.poppins(
          fontSize: 10.5,
          color: Colors.grey.shade700,
        ),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiwayatCard(BuildContext context, RiwayatBookingItem item) {
    final status = item['status']!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade400),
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
          // Baris 1: layanan & status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item['layanan']!,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _blue,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      status == 'Dibatalkan' ? Colors.grey.shade600 : _blue,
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

          // Baris 2: rute
          Row(
            children: [
              _cityColumn(
                item['asal']!,
                item['jamBerangkat']!,
                CrossAxisAlignment.start,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _dot(_blue),
                      _line(),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(LucideIcons.car, size: 18, color: _blue),
                      ),
                      _line(),
                      _dot(_orange),
                    ],
                  ),
                ),
              ),
              _cityColumn(
                item['tujuan']!,
                item['jamTiba']!,
                CrossAxisAlignment.end,
              ),
            ],
          ),
          Divider(height: 20, color: Colors.grey.shade300),

          // Baris 3: tanggal, kode, harga, lihat tiket
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _labelValue('Tanggal', item['tanggal']!),
                  const SizedBox(height: 2),
                  _labelValue('Kode', item['kode']!),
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
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailRiwayatScreen(booking: item),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lihat Tiket',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _orange,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: _orange,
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
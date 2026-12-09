import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/promo_model.dart';
import '../../providers/notification_provider.dart';
import '../../services/promo_service.dart';
import 'notifikasi_screen.dart';
import 'private_trip_screen.dart';
import 'ai_assistant_screen.dart';
import '../booking/cari_travel_screen.dart';
import '../profile/pengaturan_screen.dart';
import '../profile/pusat_bantuan_screen.dart';
import '../profile/tentang_kami_screen.dart';
import '../profile/ajukan_refund_screen.dart';
import '../profile/logout_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String? _kotaAsal;
  String? _kotaTujuan;
  DateTime? _tanggalBerangkat;

  // Promo aktif dari admin (lewat backend)
  final PromoService _promoService = PromoService();
  List<PromoModel> _promos = [];

  final List<String> _daftarKota = [
    'Jakarta',
    'Yogyakarta',
    'Malang',
    'Surabaya',
    'Bali',
  ];

  @override
  void initState() {
    super.initState();
    // Mulai cek notifikasi belum dibaca untuk badge di ikon lonceng
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationProvider>().startPolling();
      }
    });
    _loadPromos();
  }

  // Ambil promo aktif; jika gagal, bagian promo disembunyikan
  Future<void> _loadPromos() async {
    try {
      final promos = await _promoService.getActivePromos();
      if (!mounted) return;
      setState(() => _promos = promos);
    } catch (e) {
      debugPrint('Gagal memuat promo: $e');
      if (!mounted) return;
      setState(() => _promos = []);
    }
  }

  Future<void> _pilihTanggal() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _tanggalBerangkat ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );

    if (picked != null) {
      setState(() => _tanggalBerangkat = picked);
    }
  }

  String _formatTanggal(DateTime date) {
    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    final hari = date.day.toString().padLeft(2, '0');
    return '$hari ${bulan[date.month - 1]} ${date.year}';
  }

  String? _formatTanggalApi(DateTime? date) {
    if (date == null) return null;
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // Salin kode ke clipboard
  Future<void> _salinKode(String kode) async {
    await Clipboard.setData(ClipboardData(text: kode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Kode $kode berhasil disalin',
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0077CC),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  int _resolveUnreadCount(NotificationProvider notif) {
    final dynamic dyn = notif;
    try {
      final val = dyn.unreadCount;
      if (val is int) return val;
    } catch (_) {}
    try {
      final val = dyn.totalUnread;
      if (val is int) return val;
    } catch (_) {}
    try {
      final val = dyn.unreadNotificationsCount;
      if (val is int) return val;
    } catch (_) {}
    try {
      final list = dyn.notifications;
      if (list is List) {
        final unreadItems = list.where((item) {
          try {
            final dItem = item as dynamic;
            if (dItem.isRead is bool) return !(dItem.isRead as bool);
            if (dItem.readAt != null) return false;
            return true;
          } catch (_) {
            return false;
          }
        }).length;
        if (unreadItems > 0) return unreadItems;
      }
    } catch (_) {}
    return notif.hasUnread ? 1 : 0;
  }

  // 1. HEADER ATAS (TETAP / STICKY SAAT SCROLL)
  Widget _buildStickyHeader() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // LOGO DENGAN SHADING
          Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Image.asset(
              'assets/images/marlibu_logo.png',
              height: 60,
              fit: BoxFit.contain,
            ),
          ),
          Row(
            children: [
              // LONCENG NOTIFIKASI + BADGE ANGKA BELUM DIBACA
              Consumer<NotificationProvider>(
                builder: (context, notif, _) {
                  final int unreadCount = _resolveUnreadCount(notif);
                  final bool showBadge = unreadCount > 0 || notif.hasUnread;
                  final String badgeText = unreadCount > 99
                      ? '99+'
                      : (unreadCount > 0 ? '$unreadCount' : '1');

                  return Badge(
                    isLabelVisible: showBadge,
                    backgroundColor: Colors.red,
                    textColor: Colors.white,
                    textStyle: GoogleFonts.poppins(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                    offset: const Offset(-4, 6),
                    label: Text(badgeText),
                    child: IconButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotifikasiScreen(),
                          ),
                        );
                        // Sinkronkan badge setelah kembali dari layar notifikasi
                        if (!context.mounted) return;
                        context.read<NotificationProvider>().refresh();
                        // DIPERBAIKI: muat ulang promo setelah kembali
                        _loadPromos();
                      },
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: Colors.black87,
                        size: 26,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
                icon: const Icon(
                  Icons.menu_rounded,
                  color: Colors.black87,
                  size: 30,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tampilkan maksimal 3 promo di Home
    final promoTampil = _promos.take(3).toList();

    // Navbar ditangani oleh MainNavigation.
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      endDrawer: _buildSubmenuDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            _buildStickyHeader(),
            Expanded(
              // DIPERBAIKI: tarik ke bawah untuk memuat ulang promo
              child: RefreshIndicator(
                onRefresh: _loadPromos,
                child: SingleChildScrollView(
                  // DIPERBAIKI: supaya bisa ditarik walau konten pendek
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 2. CARD TUJUAN KEBERANGKATAN
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          // DIUBAH: bayangan dipertegas seperti contoh
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.18),
                              blurRadius: 18,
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
                                  'Tujuan Keberangkatan',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF0077CC),
                                  ),
                                ),
                                if (_kotaAsal != null ||
                                    _kotaTujuan != null ||
                                    _tanggalBerangkat != null)
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _kotaAsal = null;
                                        _kotaTujuan = null;
                                        _tanggalBerangkat = null;
                                      });
                                    },
                                    child: Text(
                                      'Reset',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFFFF852D),
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // LABEL KEBERANGKATAN
                            Text(
                              'Keberangkatan',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),

                            _buildDropdownKota(
                              hint: 'Pilih kota keberangkatan',
                              value: _kotaAsal,
                              onChanged: (val) =>
                                  setState(() => _kotaAsal = val),
                            ),

                            const SizedBox(height: 10),

                            // LABEL KEDATANGAN
                            Text(
                              'Kedatangan',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),

                            _buildDropdownKota(
                              hint: 'Pilih Kota Tujuan',
                              value: _kotaTujuan,
                              onChanged: (val) =>
                                  setState(() => _kotaTujuan = val),
                            ),

                            const SizedBox(height: 10),

                            // LABEL TANGGAL KEBERANGKATAN
                            Text(
                              'Tanggal Keberangkatan',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),

                            InkWell(
                              onTap: _pilihTanggal,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                height: 40,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                // DIUBAH: garis pinggir dihapus, diganti bayangan
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEBF3FC),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.15),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_month_outlined,
                                      size: 16,
                                      color: Colors.grey.shade700,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _tanggalBerangkat == null
                                          ? 'Pilih tanggal'
                                          : _formatTanggal(_tanggalBerangkat!),
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        color: _tanggalBerangkat == null
                                            ? Colors.grey.shade600
                                            : Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // TOMBOL CARI KEBERANGKATAN
                            Center(
                              child: SizedBox(
                                width: 200,
                                height: 38,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CariTravelScreen(
                                          origin: _kotaAsal,
                                          destination: _kotaTujuan,
                                          date: _formatTanggalApi(
                                              _tanggalBerangkat),
                                        ),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF852D),
                                    foregroundColor: Colors.white,
                                    elevation: 2,
                                    shadowColor: const Color(0xFFFF852D)
                                        .withOpacity(0.35),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    'Cari Keberangkatan',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 3. SECTION LAYANAN
                      Text(
                        'Layanan',
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: _buildLayananCard(
                              icon: Icons.directions_car_filled_rounded,
                              title: 'Private Trip',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PrivateTripScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildLayananCard(
                              icon: Icons.smart_toy_rounded,
                              title: 'AI Assistant',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AiAssistantScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // 4. SECTION PROMO (di bawah Layanan, kode bisa disalin)
                      // Data promo diambil dari admin lewat backend.
                      // Jika tidak ada promo aktif, bagian ini disembunyikan.
                      if (promoTampil.isNotEmpty) ...[
                        Text(
                          'Promo',
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (int i = 0; i < promoTampil.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildPromoCard(
                            title: promoTampil[i].name,
                            description: promoTampil[i].discountLabel,
                            code: promoTampil[i].code,
                          ),
                        ],
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // DROPDOWN KOTA
  Widget _buildDropdownKota({
    required String hint,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      // DIUBAH: garis pinggir dihapus, diganti bayangan
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FC),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          hint: Text(
            hint,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              color: Colors.grey.shade600,
            ),
          ),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 20,
            color: Colors.grey.shade700,
          ),
          items: _daftarKota.map((kota) {
            return DropdownMenuItem<String>(
              value: kota,
              child: Text(
                kota,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  color: Colors.black87,
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // CARD PROMO (menerima code & description langsung dari PromoModel)
  Widget _buildPromoCard({
    required String title,
    required String description,
    required String code,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF3FC),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0077CC),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              color: Colors.grey.shade700,
            ),
          ),
          if (code.isNotEmpty) ...[
            const SizedBox(height: 10),
            // DIUBAH: garis putus-putus dihapus, diganti bayangan
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // DIUBAH: tulisan "Salin" diganti ikon salin
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _salinKode(code),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 18,
                        color: Color(0xFF0077CC),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // CARD LAYANAN
  Widget _buildLayananCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: const Color(0xFFFF852D),
              size: 36,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0077CC),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SUBMENU DRAWER
  Widget _buildSubmenuDrawer() {
    final List<String> menuItems = [
      'Pengaturan',
      'Pusat Bantuan',
      'Tentang Kami',
      'Ajukan Refund',
      'Logout',
    ];

    return Align(
      alignment: Alignment.topRight,
      child: Container(
        width: 195,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        decoration: const BoxDecoration(
          color: Color(0xFF0077CC),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            bottomLeft: Radius.circular(18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 12,
              offset: Offset(-2, 4),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: menuItems.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);

                      switch (item) {
                        case 'Pengaturan':
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PengaturanScreen(),
                            ),
                          );
                          break;

                        case 'Pusat Bantuan':
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PusatBantuanScreen(),
                            ),
                          );
                          break;

                        case 'Tentang Kami':
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TentangKamiScreen(),
                            ),
                          );
                          break;

                        case 'Ajukan Refund':
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AjukanRefundScreen(),
                            ),
                          );
                          break;

                        case 'Logout':
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LogoutScreen(),
                            ),
                          );
                          break;
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0077CC),
                      elevation: 1,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      item,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
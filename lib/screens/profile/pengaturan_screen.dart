import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Notifier bahasa global sederhana (false = Bahasa Indonesia, true = English).
/// Screen lain bisa mendengarkan ValueListenableBuilder(valueListenable: appIsEnglishNotifier, ...)
/// agar ikut berubah saat bahasa diganti di Pengaturan.
final ValueNotifier<bool> appIsEnglishNotifier = ValueNotifier<bool>(false);

class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  bool _notifPerjalanan = true;
  bool _promoPenawaran = false;

  bool _isEn(bool isEnglish) => isEnglish;

  String _selectedLanguageLabel(bool isEnglish) =>
      isEnglish ? 'English' : 'Bahasa Indonesia';

  String _tr(bool isEnglish, String idText, String enText) =>
      isEnglish ? enText : idText;

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => ValueListenableBuilder<bool>(
        valueListenable: appIsEnglishNotifier,
        builder: (context, isEnglish, _) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tr(isEnglish, 'Pilih Bahasa Aplikasi', 'Select App Language'),
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildLanguageOption(
                    dialogContext: dialogContext,
                    language: 'Bahasa Indonesia',
                    targetIsEnglish: false,
                    currentIsEnglish: isEnglish,
                  ),
                  const SizedBox(height: 8),
                  _buildLanguageOption(
                    dialogContext: dialogContext,
                    language: 'English',
                    targetIsEnglish: true,
                    currentIsEnglish: isEnglish,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLanguageOption({
    required BuildContext dialogContext,
    required String language,
    required bool targetIsEnglish,
    required bool currentIsEnglish,
  }) {
    final isSelected = currentIsEnglish == targetIsEnglish;
    return InkWell(
      onTap: () {
        appIsEnglishNotifier.value = targetIsEnglish;
        Navigator.pop(dialogContext);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0077CC).withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF0077CC) : Colors.grey.shade400,
            width: isSelected ? 1.2 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              language,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? const Color(0xFF0077CC) : Colors.black87,
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: Color(0xFF0077CC),
              ),
          ],
        ),
      ),
    );
  }

  void _showDeleteAccountDialog(bool isEnglish) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.triangleAlert,
                  color: Colors.red,
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _tr(isEnglish, 'Hapus Akun?', 'Delete Account?'),
                style: GoogleFonts.poppins(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _tr(
                  isEnglish,
                  'Semua data profil dan riwayat perjalanan Anda akan dihapus secara permanen dari aplikasi ini.',
                  'All of your profile data and travel history will be permanently deleted from this app.',
                ),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  height: 1.45,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        side: BorderSide(color: Colors.grey.shade400),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _tr(isEnglish, 'Batal', 'Cancel'),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _tr(isEnglish, 'Hapus', 'Delete'),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appIsEnglishNotifier,
      builder: (context, isEnglish, _) {
        final selectedLangLabel = _selectedLanguageLabel(isEnglish);

        return Scaffold(
          backgroundColor: Colors.white,
          // 1. Header Tetap (Senada dengan Pusat Bantuan & Kebijakan Privasi)
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: false,
            titleSpacing: 0,
            toolbarHeight: 72,
            title: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Padding(
                      padding: EdgeInsets.only(top: 1.0, right: 10.0),
                      child: Icon(
                        LucideIcons.chevronLeft,
                        color: Colors.black,
                        size: 26,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tr(isEnglish, 'Pengaturan', 'Settings'),
                          style: GoogleFonts.poppins(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          _tr(isEnglish, 'Kelola Akunmu', 'Manage Your Account'),
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Konten Scrollable dengan Card Putih Ber-shading
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              // Card Menu Pengaturan
              _card(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Notifikasi Perjalanan
                    _buildToggleItem(
                      title: _tr(
                        isEnglish,
                        'Notifikasi Perjalanan',
                        'Trip Notifications',
                      ),
                      subtitle: _tr(
                        isEnglish,
                        'Info Keberangkatan & Kedatangan',
                        'Departure & Arrival Info',
                      ),
                      value: _notifPerjalanan,
                      onChanged: (val) {
                        setState(() {
                          _notifPerjalanan = val;
                        });
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),

                    // 2. Promo & Penawaran
                    _buildToggleItem(
                      title: _tr(
                        isEnglish,
                        'Promo & Penawaran',
                        'Promos & Offers',
                      ),
                      subtitle: _tr(
                        isEnglish,
                        'Diskon & Penawaran untukmu',
                        'Discounts & Offers for You',
                      ),
                      value: _promoPenawaran,
                      onChanged: (val) {
                        setState(() {
                          _promoPenawaran = val;
                        });
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),

                    // 3. Bahasa Aplikasi
                    _buildNavigationItem(
                      title: _tr(isEnglish, 'Bahasa Aplikasi', 'App Language'),
                      subtitle: _tr(
                        isEnglish,
                        'Pilih Bahasamu Sendiri ($selectedLangLabel)',
                        'Choose Your Language ($selectedLangLabel)',
                      ),
                      onTap: _showLanguageDialog,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),

                    // 4. Hapus Akun
                    _buildNavigationItem(
                      title: _tr(isEnglish, 'Hapus Akun', 'Delete Account'),
                      subtitle: _tr(
                        isEnglish,
                        'Hapus akun dari Aplikasi ini',
                        'Delete account from this App',
                      ),
                      isDestructive: true,
                      onTap: () => _showDeleteAccountDialog(isEnglish),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: child,
      );

  Widget _buildToggleItem({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Transform.scale(
          scale: 0.85,
          child: Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: const Color(0xFF0077CC),
            inactiveThumbColor: Colors.black87,
            inactiveTrackColor: Colors.white,
            trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
              (states) {
                if (states.contains(WidgetState.selected)) {
                  return const Color(0xFF0077CC);
                }
                return Colors.black87;
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavigationItem({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDestructive ? Colors.red : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: isDestructive ? Colors.red : Colors.black87,
            ),
          ],
        ),
      ),
    );
  }
}
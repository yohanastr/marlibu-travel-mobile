import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

typedef ChatBubbleItem = Map<String, dynamic>;

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _inputController = TextEditingController();

  String? _selectedPertanyaan;
  String? _selectedBudget;
  final List<ChatBubbleItem> _chatHistory = [];

  final List<String> _rekomendasiPertanyaan = [
    'Rekomendasi wisata di Yogyakarta',
    'Kuliner khas Malang',
    'Susun jadwal selama liburan',
  ];

  final List<String> _pilihanBudget = [
    '1 Jt - 1.5 Jt',
    '1.5 Jt - 2.5 Jt',
    '2.5 Jt - 4 Jt',
  ];

  void _kirimPertanyaan({String? customText}) {
    String pesanUser = '';

    if (customText != null && customText.trim().isNotEmpty) {
      pesanUser = customText.trim();
    } else if (_selectedPertanyaan != null) {
      final budgetLabel = _selectedBudget ?? '1 Jt - 1.5 Jt';
      pesanUser = '$_selectedPertanyaan\nBudget $budgetLabel';
    } else if (_selectedBudget != null) {
      pesanUser = 'Rekomendasi wisata di Yogyakarta\nBudget $_selectedBudget';
    }

    if (pesanUser.isEmpty) return;

    final hasil = _buatJawabanSimulasi(pesanUser);

    setState(() {
      _chatHistory.add({
        'isUser': true,
        'isWarning': false,
        'text': pesanUser,
      });
      _chatHistory.add({
        'isUser': false,
        'isWarning': hasil['isWarning'],
        'text': hasil['text'],
      });
      _inputController.clear();
    });
  }

  Map<String, dynamic> _buatJawabanSimulasi(String query) {
    final q = query.toLowerCase();

    if (q.contains('yogyakarta') || q.contains('jogja')) {
      return {
        'isWarning': false,
        'text': 'Rekomendasi Destinasi Wisata\n'
            'Terpopuler & Hemat:\n'
            'Jalan Malioboro\n'
            '4.8 stars rating 4.8\n'
            'Jalan Malioboro merupakan pusat ikonik kota Yogyakarta yang menjadi tempat favorit para wisatawan untuk menikmati suasana kota dan berburu jajanan khas.\n'
            '• Harga tiket: Gratis (hanya bayar parkir jika membawa kendaraan).\n'
            '• Fasilitas & Daya Tarik: Area pejalan kaki yang luas, musisi jalanan, kuliner angkringan, serta dekat dengan Pasar Beringharjo untuk membeli oleh-oleh.',
      };
    } else if (q.contains('malang')) {
      return {
        'isWarning': false,
        'text': 'Rekomendasi Kuliner Khas Malang:\n'
            'Bakso President & Pos Ketan Legenda 1967\n'
            '4.9 stars rating 4.9\n'
            '• Bakso President: Terkenal dengan bakso bakar dan pemandangan unik di pinggir rel kereta api.\n'
            '• Pos Ketan Legenda (Alun-Alun Batu): Menyajikan ketan hangat dengan berbagai topping keju, susu, dan durian.\n'
            '• Estimasi biaya: Rp 15.000 - Rp 35.000 per porsi.',
      };
    } else if (q.contains('jadwal') || q.contains('itinerary')) {
      return {
        'isWarning': false,
        'text': 'Rekomendasi Itinerary Liburan:\n'
            '• Hari 1 (07.00): Penjemputan armada Marlibu Travel menuju destinasi utama & wisata kuliner siang.\n'
            '• Hari 1 (15.00): Check-in penginapan & jalan santai sore di pusat kota.\n'
            '• Hari 2 (08.00): Kunjungan pusat oleh-oleh khas daerah sebelum perjalanan pulang.',
      };
    }

    return {
      'isWarning': true,
      'text': 'Pertanyaan ini tidak terdapat di bagian rekomendasi AI Travel.\n'
          'Silakan pilih atau ketik pertanyaan seputar:\n'
          '• Rekomendasi wisata di Yogyakarta\n'
          '• Kuliner khas Malang\n'
          '• Susun jadwal selama liburan',
    };
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool sudahMulaiChat = _chatHistory.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER ATAS "< AI Assistant" (Sama persis seperti "< Private Trip")
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 20, 8),
              child: InkWell(
                onTap: () {
                  if (sudahMulaiChat) {
                    setState(() {
                      _chatHistory.clear();
                      _selectedPertanyaan = null;
                      _selectedBudget = null;
                    });
                  } else {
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
                        'AI Assistant',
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

            // IKON BOT & SUBJUDUL DI TENGAH
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF3FC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF0077CC).withOpacity(0.25),
                        width: 1.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.smart_toy_rounded,
                      color: Color(0xFFFF852D),
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'AI Travel',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0077CC),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Asisten pintar untuk rencana liburanmu',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFFF852D),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),

            // 2. KONTEN TENGAH
            Expanded(
              child: sudahMulaiChat
                  ? _buildChatConversation()
                  : _buildInitialPromptCards(),
            ),

            // 3. KOLOM INPUT PENCARIAN BAWAH
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF3FC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade400, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Icon(
                      LucideIcons.search,
                      size: 16,
                      color: Colors.grey.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (val) =>
                            _kirimPertanyaan(customText: val),
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: Colors.black87,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Masukkan Pertanyaan',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_inputController.text.isNotEmpty)
                      IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          LucideIcons.send,
                          size: 17,
                          color: Color(0xFFFF852D),
                        ),
                        onPressed: () =>
                            _kirimPertanyaan(customText: _inputController.text),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // TAMPILAN AWAL: Card #EBF3FC dengan border & shadow senada HomeScreen
  Widget _buildInitialPromptCards() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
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
                  'Rekomendasi Pertanyaan',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0077CC),
                  ),
                ),
                const SizedBox(height: 10),
                ..._rekomendasiPertanyaan.map((pertanyaan) {
                  final isSelected = _selectedPertanyaan == pertanyaan;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () {
                        setState(() => _selectedPertanyaan = pertanyaan);
                        _kirimPertanyaan();
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF0077CC)
                                : Colors.grey.shade400,
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          pertanyaan,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Card 2: Pilih budget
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
                  'Pilih Budget',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFF852D),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: _pilihanBudget.map((budget) {
                    final isSelected = _selectedBudget == budget;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: budget == _pilihanBudget.last ? 0 : 8,
                        ),
                        child: InkWell(
                          onTap: () {
                            setState(() => _selectedBudget = budget);
                            _kirimPertanyaan();
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF0077CC)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF0077CC)
                                    : Colors.grey.shade400,
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              budget,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF0077CC),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // TAMPILAN PERCAKAPAN AKTIF
  Widget _buildChatConversation() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: _chatHistory.length,
      itemBuilder: (context, index) {
        final chat = _chatHistory[index];
        final bool isUser = chat['isUser'];
        final bool isWarning = chat['isWarning'] == true;

        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            decoration: BoxDecoration(
              color: isWarning
                  ? const Color(0xFFFFF7ED)
                  : (isUser ? const Color(0xFFEBF3FC) : Colors.white),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isWarning
                    ? const Color(0xFFFF852D)
                    : (isUser
                        ? const Color(0xFF0077CC).withOpacity(0.25)
                        : Colors.grey.shade400),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isWarning) ...[
                  const Padding(
                    padding: EdgeInsets.only(top: 1, right: 8),
                    child: Icon(
                      LucideIcons.circleAlert,
                      size: 16,
                      color: Color(0xFFFF852D),
                    ),
                  ),
                ],
                Flexible(
                  child: Text(
                    chat['text'],
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      height: 1.45,
                      color: isWarning
                          ? const Color(0xFF9A3412)
                          : Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
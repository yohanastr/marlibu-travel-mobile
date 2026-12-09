import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../services/ai_service.dart';

typedef ChatBubbleItem = Map<String, dynamic>;

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  // Shadow kartu besar, disamakan dengan kartu promo di HomeScreen
  static final List<BoxShadow> _shadowKartu = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.10),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  // Shadow item kecil (tombol pertanyaan, pilihan budget, gelembung chat, input)
  static final List<BoxShadow> _shadowItem = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.10),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AiService _aiService = AiService();

  String? _selectedPertanyaan;
  String? _selectedBudget;
  final List<ChatBubbleItem> _chatHistory = [];

  bool _isLoading = false;

  // Naik setiap percakapan direset, supaya jawaban lama yang datang
  // terlambat tidak muncul di percakapan baru.
  int _chatSession = 0;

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

  // Pesan yang dikirim saat kartu budget ditekan: hanya soal budget,
  // tanpa menyebut tujuan wisata tertentu.
  String _pesanBudget(String budget) {
    return 'Saya punya budget $budget untuk liburan. Apa rekomendasinya?';
  }

  // Riwayat yang dikirim ke AI agar jawabannya nyambung (maksimal 10 pesan).
  // Gelembung peringatan/error tidak ikut, begitu juga pesan pengguna
  // yang gagal dijawab.
  List<Map<String, String>> _buatRiwayat() {
    final hasil = <Map<String, String>>[];

    for (var i = 0; i < _chatHistory.length; i++) {
      final chat = _chatHistory[i];
      if (chat['isWarning'] == true) continue;

      final bool isUser = chat['isUser'] == true;
      final bool gagalDijawab = isUser &&
          i + 1 < _chatHistory.length &&
          _chatHistory[i + 1]['isWarning'] == true;
      if (gagalDijawab) continue;

      hasil.add({
        'role': isUser ? 'user' : 'model',
        'text': chat['text'].toString(),
      });
    }

    return hasil.length > 10 ? hasil.sublist(hasil.length - 10) : hasil;
  }

  void _scrollKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _kirimPertanyaan({String? customText}) async {
    if (_isLoading) return;

    String pesanUser = '';

    if (customText != null && customText.trim().isNotEmpty) {
      pesanUser = customText.trim();
    } else if (_selectedPertanyaan != null) {
      pesanUser = _selectedPertanyaan!;
    }

    if (pesanUser.isEmpty) return;

    // Riwayat diambil SEBELUM pesan baru ditambahkan
    final riwayat = _buatRiwayat();
    final session = _chatSession;

    setState(() {
      _chatHistory.add({
        'isUser': true,
        'isWarning': false,
        'text': pesanUser,
      });
      _inputController.clear();
      _isLoading = true;
    });
    _scrollKeBawah();

    final result = await _aiService.sendMessage(
      message: pesanUser,
      history: riwayat,
    );

    // Layar sudah ditutup atau percakapan sudah direset
    if (!mounted || session != _chatSession) return;

    setState(() {
      _isLoading = false;

      if (result['success'] == true) {
        _chatHistory.add({
          'isUser': false,
          'isWarning': false,
          'text': result['reply'],
        });
      } else {
        _chatHistory.add({
          'isUser': false,
          'isWarning': true,
          'text': result['message'] ??
              'Asisten AI sedang tidak dapat menjawab. Coba lagi nanti.',
        });
      }
    });
    _scrollKeBawah();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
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
                      _isLoading = false;
                      _chatSession++;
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
                        color: const Color(0xFF0077CC).withValues(alpha: 0.25),
                        width: 1.0,
                      ),
                      boxShadow: _shadowItem,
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

            // 3. KOLOM INPUT PENCARIAN BAWAH (tanpa stroke, hanya shadow)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEBF3FC),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: _shadowItem,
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
                        maxLength: 500,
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
                          counterText: '',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_inputController.text.isNotEmpty)
                      IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          LucideIcons.send,
                          size: 17,
                          color: _isLoading
                              ? Colors.grey.shade500
                              : const Color(0xFFFF852D),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _kirimPertanyaan(
                                  customText: _inputController.text,
                                ),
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

  // TAMPILAN AWAL: card #EBF3FC tanpa stroke, tombol di dalamnya juga tanpa stroke
  Widget _buildInitialPromptCards() {
    return SingleChildScrollView(
      // Padding bawah lebih besar supaya shadow kartu terakhir tidak terpotong
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEBF3FC),
              borderRadius: BorderRadius.circular(18),
              boxShadow: _shadowKartu,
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
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () {
                        setState(() => _selectedPertanyaan = pertanyaan);
                        _kirimPertanyaan(customText: pertanyaan);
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
                          boxShadow: _shadowItem,
                        ),
                        child: Text(
                          pertanyaan,
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF0077CC)
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Card 2: Rekomendasi budget (langsung membahas budget, bukan wisata tertentu)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEBF3FC),
              borderRadius: BorderRadius.circular(18),
              boxShadow: _shadowKartu,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rekomendasi Budget',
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
                            _kirimPertanyaan(customText: _pesanBudget(budget));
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
                              boxShadow: _shadowItem,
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
    final int totalItem = _chatHistory.length + (_isLoading ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      // Padding atas/bawah lebih besar supaya shadow gelembung tidak terpotong
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      itemCount: totalItem,
      itemBuilder: (context, index) {
        // Item terakhir saat menunggu jawaban = gelembung "sedang mengetik"
        if (index == _chatHistory.length) {
          return _buildTypingBubble();
        }

        final chat = _chatHistory[index];
        final bool isUser = chat['isUser'];
        final bool isWarning = chat['isWarning'] == true;

        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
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
                        ? const Color(0xFF0077CC).withValues(alpha: 0.25)
                        : Colors.grey.shade400),
                width: 1.0,
              ),
              boxShadow: _shadowItem,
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
                    chat['text'].toString(),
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

  // Gelembung saat menunggu jawaban AI
  Widget _buildTypingBubble() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade400, width: 1.0),
          boxShadow: _shadowItem,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF0077CC),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'AI Travel sedang mengetik...',
              style: GoogleFonts.poppins(
                fontSize: 11.5,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
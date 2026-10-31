import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../data/notes_store.dart';
import '../../services/gemini_service.dart';
import '../../services/firestore_service.dart';

class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  late String _selectedNote;
  int _mode = 0; // 0: Soru-Cevap, 1: Flashcard, 2: Serbest
  bool _loading = false;

  // MCQ
  final List<Map<String, dynamic>> _messages = [];
  int _currentQ = 0;
  int _totalQ = 5;
  List<Map<String, dynamic>> _questions = [];

  // Flashcard
  List<Map<String, String>> _flashcards = [];
  int _cardIndex = 0;
  bool _cardFlipped = false;

  // Serbest sohbet
  final List<Map<String, String>> _chatHistory = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<String> get _dersAdlari {
    final notlar = NotesStore.notes
        .where((n) => (n.content ?? '').trim().isNotEmpty)
        .map((n) => n.title)
        .toList();
    final dersler = MockData.dersler.map((d) => d.name).toList();
    return ['Tüm Dersler', ...notlar, ...dersler];
  }

  @override
  void initState() {
    super.initState();
    _selectedNote = _dersAdlari.first;
    _startMode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String get _noteContent {
    // Yüklenen bir not seçiliyse gerçek içeriğini kullan
    final uploaded = NotesStore.notes.where(
        (n) => n.title == _selectedNote && (n.content ?? '').trim().isNotEmpty);
    if (uploaded.isNotEmpty) {
      final c = uploaded.first.content!;
      return c.length > 6000 ? c.substring(0, 6000) : c;
    }
    if (_selectedNote == 'Tüm Dersler') {
      final dersler = MockData.dersler.map((d) => d.name).join(', ');
      return 'Bu dönem okunan dersler: $dersler. '
          'Türk üniversite müfredatına uygun, bu derslerden genel sorular üret.';
    }
    return 'Ders: $_selectedNote. '
        'Türk üniversite müfredatına uygun, bu dersin temel kavramları hakkında sorular üret.';
  }

  Future<void> _startMode() async {
    setState(() {
      _loading = true;
      _messages.clear();
      _questions.clear();
      _flashcards.clear();
      _chatHistory.clear();
      _currentQ = 0;
      _cardIndex = 0;
      _cardFlipped = false;
    });

    try {
      if (_mode == 0) {
        // MCQ modu
        final qs = await GeminiService.generateMCQ(_noteContent, count: 5);
        if (!mounted) return;
        setState(() {
          _questions = qs;
          _totalQ = qs.length;
          _messages.add({
            'isAi': true,
            'text': '$_selectedNote notundan ${qs.length} soru hazırladım. Başarılar!',
            'options': null,
          });
          if (qs.isNotEmpty) _addQuestion(0);
        });
      } else if (_mode == 1) {
        // Flashcard modu
        final cards = await GeminiService.generateFlashcards(_noteContent, count: 8);
        if (!mounted) return;
        setState(() => _flashcards = cards);
      } else {
        // Serbest sohbet
        if (!mounted) return;
        setState(() {
          _chatHistory.add({
            'role': 'model',
            'text': 'Merhaba! $_selectedNote konusunda sana yardımcı olmaya hazırım. Ne sormak istersin?',
          });
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add({'isAi': true, 'text': 'AI bağlantısında hata oluştu: $e', 'options': null});
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addQuestion(int index) {
    if (index >= _questions.length) return;
    final q = _questions[index];
    _messages.add({
      'isAi': true,
      'text': q['question'] as String,
      'options': (q['options'] as List).cast<String>(),
      'correct': q['correctIndex'] as int,
      'explanation': q['explanation'] as String? ?? '',
      'answered': -1,
      'questionIndex': index,
    });
    _currentQ = index + 1;
  }

  Future<bool> _checkAndConsumeLimit() async {
    final remaining = await FirestoreService.getRemainingAiMessages();
    if (!mounted) return false;

    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Günlük 5 mesaj limitine ulaştın. Yarın tekrar kullanabilirsin.'),
          duration: Duration(seconds: 3),
        ),
      );
      return false;
    }

    await FirestoreService.consumeAiMessage();
    if (!mounted) return false;

    if (remaining == 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Son mesaj hakkın kullanıldı! Yarın 5 yeni hak kazanacaksın.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
    return true;
  }

  // Seçili notun içeriğini sohbet bağlamı olarak başa ekler
  List<Map<String, String>> _withNoteContext(List<Map<String, String>> history) {
    return [
      {'role': 'user', 'text': 'Şu not üzerinde çalışıyoruz:\n$_noteContent'},
      {'role': 'model', 'text': 'Anladım, bu not üzerinden yardımcı olacağım.'},
      ...history,
    ];
  }

  Future<void> _sendFreeMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;

    if (!await _checkAndConsumeLimit()) return;

    _controller.clear();
    setState(() {
      _chatHistory.add({'role': 'user', 'text': text});
      _loading = true;
    });
    _scrollToBottom();

    try {
      final reply = await GeminiService.chat(_withNoteContext(_chatHistory));
      if (!mounted) return;
      setState(() => _chatHistory.add({'role': 'model', 'text': reply}));
    } catch (e) {
      if (!mounted) return;
      setState(() => _chatHistory.add({'role': 'model', 'text': 'Hata oluştu, tekrar dene.'}));
    } finally {
      if (mounted) setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  // Soru-Cevap modunda serbest soru sorma
  Future<void> _sendQuestion() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _loading) return;

    if (!await _checkAndConsumeLimit()) return;

    _controller.clear();
    setState(() {
      _messages.add({'isAi': false, 'text': text, 'options': null});
      _loading = true;
    });
    _scrollToBottom();

    try {
      final reply = await GeminiService.chat(_withNoteContext([
        {'role': 'user', 'text': text},
      ]));
      if (!mounted) return;
      setState(() => _messages.add({'isAi': true, 'text': reply, 'options': null}));
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.add({'isAi': true, 'text': 'Hata oluştu, tekrar dene.', 'options': null}));
    } finally {
      if (mounted) setState(() => _loading = false);
      _scrollToBottom();
    }
  }

  void _onOptionTapped(int msgIndex, int optionIndex) {
    final msg = _messages[msgIndex];
    if ((msg['answered'] as int) != -1) return;

    setState(() {
      _messages[msgIndex]['answered'] = optionIndex;
      final correct = msg['correct'] as int;
      final isCorrect = optionIndex == correct;
      final explanation = msg['explanation'] as String;

      _messages.add({
        'isAi': true,
        'text': isCorrect
            ? '✓ Doğru! ${explanation.isNotEmpty ? explanation : "Harika iş!"}'
            : '✗ Yanlış. Doğru cevap: "${(msg['options'] as List<String>)[correct]}". $explanation',
        'options': null,
      });

      final next = (msg['questionIndex'] as int) + 1;
      if (next < _questions.length) {
        _addQuestion(next);
      } else {
        _messages.add({'isAi': true, 'text': 'Tüm soruları tamamladın! Tekrar başlamak için modu değiştir.', 'options': null});
      }
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _header(context),
          _noteSelector(),
          _modeBar(),
          if (_mode == 0) _progressIndicator(),
          Expanded(child: _body()),
          if (_mode != 1) _inputRow(),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AI Asistan', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
              Text('Notlarından öğren, sınava hazırlan', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _noteSelector() {
    final notes = _dersAdlari;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 12, bottom: 6),
            child: Text('HANGİ NOTTAN ÇALIŞIYORSUN?',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textSecondary, letterSpacing: 0.5)),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: notes.map((n) {
                final active = _selectedNote == n;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () {
                      if (_selectedNote == n) return;
                      setState(() => _selectedNote = n);
                      _startMode();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(n,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: active ? Colors.white : AppColors.primaryDark)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeBar() {
    final modes = [
      (Icons.help_outline_rounded, 'Soru-Cevap'),
      (Icons.style_outlined, 'Flashcard'),
      (Icons.chat_outlined, 'Serbest'),
    ];
    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.white,
      child: Row(
        children: modes.asMap().entries.map((entry) {
          final i = entry.key;
          final active = _mode == i;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                if (_mode == i) return;
                setState(() => _mode = i);
                _startMode();
              },
              child: Container(
                margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: active ? AppColors.primary : AppColors.border, width: 0.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(entry.value.$1, size: 14, color: active ? Colors.white : AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(entry.value.$2,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: active ? Colors.white : AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _progressIndicator() {
    if (_totalQ == 0) return const SizedBox.shrink();
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Text('$_currentQ/$_totalQ', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: List.generate(_totalQ, (i) => Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i < _totalQ - 1 ? 3 : 0),
                  decoration: BoxDecoration(
                    color: i < _currentQ ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              )),
            ),
          ),
          const SizedBox(width: 8),
          Text('Soru $_currentQ', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _mode == 1 && _flashcards.isEmpty) {
      return const Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('AI flashcard hazırlıyor...', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        ],
      ));
    }
    if (_mode == 1) return _flashcardBody();
    return _chatBody();
  }

  // ── MCQ & Serbest chat ──
  Widget _chatBody() {
    final items = _mode == 2 ? _chatHistory : _messages;
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: items.length + (_loading ? 1 : 0),
      itemBuilder: (context, i) {
        if (_loading && i == items.length) {
          return _typingBubble();
        }
        if (_mode == 2) {
          final msg = _chatHistory[i];
          return msg['role'] == 'model' ? _aiBubble(msg['text']!, null, -1, -1, '', i) : _userBubble(msg['text']!);
        } else {
          final msg = _messages[i];
          if (msg['isAi'] == true) {
            return _aiBubble(
              msg['text'] as String,
              msg['options'] as List<String>?,
              msg['answered'] as int? ?? -1,
              msg['correct'] as int? ?? -1,
              msg['explanation'] as String? ?? '',
              i,
            );
          }
          return _userBubble(msg['text'] as String);
        }
      },
    );
  }

  Widget _aiBubble(String text, List<String>? options, int answered, int correct, String explanation, int msgIndex) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI Asistan', style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(12),
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.primaryDeep, height: 1.5)),
          ),
          if (options != null) ...[
            const SizedBox(height: 8),
            ...options.asMap().entries.map((opt) {
              final i = opt.key;
              Color bg = Colors.white;
              Color border = AppColors.border;
              if (answered != -1) {
                if (i == correct) { bg = AppColors.greenLight; border = AppColors.green; }
                else if (i == answered) { bg = AppColors.redLight; border = AppColors.red; }
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: GestureDetector(
                  onTap: answered == -1 ? () => _onOptionTapped(msgIndex, i) : null,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: border, width: 0.5),
                    ),
                    child: Text(opt.value, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _userBubble(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
              bottomLeft: Radius.circular(12),
            ),
          ),
          child: Text(text, style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.5)),
        ),
      ),
    );
  }

  Widget _typingBubble() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(12),
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: const SizedBox(
          height: 16, width: 40,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
        ),
      ),
    );
  }

  // ── Flashcard ──
  Widget _flashcardBody() {
    if (_flashcards.isEmpty) {
      return const Center(child: Text('Flashcard bulunamadı.', style: TextStyle(color: AppColors.textSecondary)));
    }
    final card = _flashcards[_cardIndex];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${_cardIndex + 1} / ${_flashcards.length}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              Text(_cardFlipped ? 'Arka yüz' : 'Ön yüz',
                  style: const TextStyle(fontSize: 12, color: AppColors.primary)),
            ],
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _cardFlipped = !_cardFlipped),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _cardFlipped ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 0.5),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_cardFlipped ? Icons.lightbulb_outline : Icons.help_outline,
                        color: _cardFlipped ? Colors.white60 : AppColors.primary, size: 32),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        _cardFlipped ? (card['back'] ?? '') : (card['front'] ?? ''),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: _cardFlipped ? Colors.white : AppColors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(_cardFlipped ? 'Tekrar görmek için dokun' : 'Cevap için dokun',
                        style: TextStyle(
                          fontSize: 11,
                          color: _cardFlipped ? Colors.white54 : AppColors.textTertiary,
                        )),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cardIndex > 0
                      ? () => setState(() { _cardIndex--; _cardFlipped = false; })
                      : null,
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Önceki'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _cardIndex < _flashcards.length - 1
                      ? () => setState(() { _cardIndex++; _cardFlipped = false; })
                      : null,
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('Sonraki'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inputRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              onSubmitted: (_) => _mode == 2 ? _sendFreeMessage() : _sendQuestion(),
              decoration: InputDecoration(
                hintText: _mode == 0 ? 'Soru sor...' : 'Mesaj yaz...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                  borderSide: BorderSide(color: AppColors.border, width: 0.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                  borderSide: BorderSide(color: AppColors.border, width: 0.5),
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                filled: true,
                fillColor: AppColors.background,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _loading ? null : (_mode == 2 ? _sendFreeMessage : _sendQuestion),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: _loading ? AppColors.border : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

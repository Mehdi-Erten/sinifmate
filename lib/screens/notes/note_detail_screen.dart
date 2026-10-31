import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/note_model.dart';
import '../ai/ai_screen.dart';

class NoteDetailScreen extends StatelessWidget {
  final NoteModel note;
  const NoteDetailScreen({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.primary,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(note.title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                  Text('${note.courseName} · ${note.pageCount} sayfa',
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
                ],
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.share_outlined, color: Colors.white),
                  onPressed: () {},
                ),
              ],
              bottom: const TabBar(
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                indicatorColor: Colors.white,
                indicatorWeight: 2,
                tabs: [
                  Tab(text: 'Özet'),
                  Tab(text: 'Soru Bankası'),
                  Tab(text: 'Flashcard'),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _OzetTab(note: note),
              _SoruTab(note: note),
              _FlashcardTab(note: note),
            ],
          ),
        ),
      ),
    );
  }
}

class _OzetTab extends StatelessWidget {
  final NoteModel note;
  const _OzetTab({required this.note});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI Özeti', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          const Text(
            'Ağaç yapıları, hiyerarşik veri depolamak için kullanılan doğrusal olmayan veri yapılarıdır. Kök (root) düğümden başlayarak alt düğümlere doğru dallanır.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.7),
          ),
          const SizedBox(height: 14),
          _topicCard('İkili Ağaç (Binary Tree)', 'Her düğümün en fazla iki çocuğu olabilir: sol ve sağ. Temel yapı taşı olarak kullanılır.'),
          const SizedBox(height: 8),
          _topicCard('AVL Ağacı', 'Dengeli ikili arama ağacı. Her düğümde sol-sağ yükseklik farkı en fazla 1 olmalıdır.'),
          const SizedBox(height: 8),
          _topicCard('Gezinme Yöntemleri', 'Inorder (sol-kök-sağ), Preorder (kök-sol-sağ), Postorder (sol-sağ-kök).\nSınav çıkma ihtimali yüksek!'),
          const SizedBox(height: 8),
          _topicCard('Heap Yapısı', 'Öncelik kuyruğu uygulamalarında kullanılır. Max-heap ve min-heap olmak üzere iki türü vardır.'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiScreen())),
              icon: const Icon(Icons.smart_toy_outlined, size: 18),
              label: const Text('AI ile pratik yap'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topicCard(String title, String body) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5)),
        ],
      ),
    );
  }
}

class _SoruTab extends StatefulWidget {
  final NoteModel note;
  const _SoruTab({required this.note});

  @override
  State<_SoruTab> createState() => _SoruTabState();
}

class _SoruTabState extends State<_SoruTab> {
  final List<Map<String, dynamic>> _questions = [
    {
      'q': 'AVL ağacında dengeleme işlemi hangi koşulda gerçekleşir?',
      'options': ['Her ekleme sonrası', 'Yükseklik farkı 0 olunca', 'Yükseklik farkı 2 olunca', 'Sadece silme sonrası'],
      'correct': 2,
      'selected': -1,
    },
    {
      'q': 'İkili arama ağacında (BST) arama işleminin en kötü durum zaman karmaşıklığı nedir?',
      'options': ['O(1)', 'O(n)', 'O(log n)', 'O(n²)'],
      'correct': 1,
      'selected': -1,
    },
    {
      'q': 'Inorder gezinmede düğümler hangi sırayla ziyaret edilir?',
      'options': ['Kök → Sol → Sağ', 'Sol → Sağ → Kök', 'Sol → Kök → Sağ', 'Sağ → Kök → Sol'],
      'correct': 2,
      'selected': -1,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_questions.length} Soru Üretildi',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          ..._questions.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _questionCard(entry.key, entry.value),
              )),
        ],
      ),
    );
  }

  Widget _questionCard(int index, Map<String, dynamic> q) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SORU ${index + 1}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primary)),
          const SizedBox(height: 6),
          Text(q['q'], style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.5)),
          const SizedBox(height: 10),
          ...(q['options'] as List<String>).asMap().entries.map((opt) {
            final i = opt.key;
            final selected = q['selected'] as int;
            Color bg = Colors.white;
            Color border = AppColors.border;
            if (selected != -1) {
              if (i == q['correct']) { bg = AppColors.greenLight; border = AppColors.green; }
              else if (i == selected) { bg = AppColors.redLight; border = AppColors.red; }
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GestureDetector(
                onTap: selected == -1
                    ? () => setState(() => _questions[index]['selected'] = i)
                    : null,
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
      ),
    );
  }
}

class _FlashcardTab extends StatelessWidget {
  final NoteModel note;
  const _FlashcardTab({required this.note});

  @override
  Widget build(BuildContext context) {
    final cards = [
      {'q': 'AVL Ağacı nedir?', 'a': 'Her düğümün sol ve sağ alt ağaçları arasındaki yükseklik farkının en fazla 1 olduğu dengeli ikili arama ağacıdır.'},
      {'q': 'Inorder gezinme sırası?', 'a': 'Sol alt ağaç → Kök → Sağ alt ağaç'},
      {'q': 'Heap nedir?', 'a': 'Öncelik kuyruğu uygulamalarında kullanılan, her düğümün çocuklarından büyük (max-heap) veya küçük (min-heap) olduğu ağaç yapısıdır.'},
      {'q': 'BST\'de arama karmaşıklığı?', 'a': 'Dengeli ağaçta O(log n), dengesiz (en kötü) durumda O(n)'},
      {'q': 'Preorder gezinme sırası?', 'a': 'Kök → Sol alt ağaç → Sağ alt ağaç'},
      {'q': 'Postorder gezinme sırası?', 'a': 'Sol alt ağaç → Sağ alt ağaç → Kök'},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${cards.length} Flashcard', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          ...cards.map((card) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _FlashCard(q: card['q']!, a: card['a']!),
              )),
        ],
      ),
    );
  }
}

class _FlashCard extends StatefulWidget {
  final String q;
  final String a;
  const _FlashCard({required this.q, required this.a});

  @override
  State<_FlashCard> createState() => _FlashCardState();
}

class _FlashCardState extends State<_FlashCard> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _revealed = !_revealed),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TANIM', style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
            const SizedBox(height: 6),
            Text(widget.q, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
            if (_revealed) ...[
              const SizedBox(height: 8),
              const Divider(color: AppColors.border, thickness: 0.5),
              const SizedBox(height: 8),
              Text(widget.a, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
            ] else ...[
              const SizedBox(height: 8),
              const Text('Cevabı görmek için dokun', style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
            ],
          ],
        ),
      ),
    );
  }
}

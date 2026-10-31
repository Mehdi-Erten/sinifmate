import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  static const _faqs = [
    _Category(
      title: 'Genel',
      icon: Icons.info_outline,
      items: [
        _Faq(
          q: 'SınıfMate nedir?',
          a:
              'SınıfMate, Türkiye\'deki üniversite öğrencileri için geliştirilmiş akıllı bir asistan uygulamasıdır. Not takibi, sınav takvimi, GNO hesaplama ve yapay zeka destekli öğrenme araçları sunar.',
        ),
        _Faq(
          q: 'Uygulamayı kullanmak ücretli mi?',
          a:
              'Temel özellikler tamamen ücretsizdir. Günlük 5 AI mesaj hakkın vardır. Reklam izleyerek ek mesaj hakkı kazanabilir ya da Pro\'ya geçerek sınırsız kullanabilirsin.',
        ),
        _Faq(
          q: 'Hangi cihazlarda çalışır?',
          a:
              'Şu anda Android cihazlarda kullanılabilir. iOS desteği yakında eklenecek.',
        ),
        _Faq(
          q: 'İnternet bağlantısı gerekli mi?',
          a:
              'AI özellikleri ve Firebase senkronizasyonu için internet bağlantısı gerekir. Bağlantı kesildiğinde uygulama seni uyarır.',
        ),
      ],
    ),
    _Category(
      title: 'AI Asistan',
      icon: Icons.auto_awesome_outlined,
      items: [
        _Faq(
          q: 'AI asistan ne yapabilir?',
          a:
              'AI asistan üç modda çalışır:\n\n• Serbest Sohbet — ders konuları hakkında sorular sorabilirsin\n• Çoktan Seçmeli — notlarından otomatik soru üretir\n• Flashcard — notlarından ezber kartları oluşturur',
        ),
        _Faq(
          q: 'Günlük mesaj limitim doldu, ne yapabilirim?',
          a:
              'İki seçeneğin var:\n\n• Reklam İzle — 5 ek mesaj hakkı kazanırsın\n• Pro\'ya Geç — günlük limit olmadan sınırsız kullanırsın',
        ),
        _Faq(
          q: 'AI cevapları her zaman doğru mudur?',
          a:
              'AI asistan Gemini modeli üzerinde çalışır ve genel olarak doğru sonuçlar üretir, ancak kritik akademik kararlar için hocana danışmanı öneririz. AI yanılabilir.',
        ),
        _Faq(
          q: 'Flashcard ve sorular neye göre oluşturuluyor?',
          a:
              'Seçtiğin not içeriğine göre otomatik üretilir. Not içeriği ne kadar detaylı olursa sorular ve kartlar o kadar kaliteli olur.',
        ),
      ],
    ),
    _Category(
      title: 'Hesap & Güvenlik',
      icon: Icons.shield_outlined,
      items: [
        _Faq(
          q: 'Şifremi unuttum, ne yapmalıyım?',
          a:
              'Giriş ekranında "Şifremi Unuttum?" butonuna bas. E-posta adresini gir, şifre sıfırlama bağlantısı gönderilecek.',
        ),
        _Faq(
          q: 'Üniversite veya bölümümü değiştirebilir miyim?',
          a:
              'Evet. Profil ekranında sağ üstteki "Düzenle" butonuna bas. Üniversite, bölüm ve sınıf bilgilerini güncelleyebilirsin.',
        ),
        _Faq(
          q: 'Hesabımı nasıl silebilirim?',
          a:
              'Profil → "Hesabı Sil" seçeneğinden silebilirsin. Bu işlem geri alınamaz; tüm verilerini kalıcı olarak siler.',
        ),
        _Faq(
          q: 'Verilerim güvende mi?',
          a:
              'Tüm veriler Firebase üzerinde şifreli olarak saklanır. Şifren hiçbir zaman düz metin olarak tutulmaz. Hesabını sildiğinde verilerinin tamamı sunucudan kaldırılır.',
        ),
      ],
    ),
    _Category(
      title: 'Teknik Sorunlar',
      icon: Icons.build_outlined,
      items: [
        _Faq(
          q: 'Uygulama açılmıyor veya donuyor, ne yapmalıyım?',
          a:
              'Uygulamayı tamamen kapatıp tekrar aç. Sorun devam ederse uygulamayı kaldırıp yeniden yükle. Verilerini kaybetmezsin, Firebase\'de yedekli.',
        ),
        _Faq(
          q: 'Bildirimler gelmiyor, neden?',
          a:
              'Profil → Bildirim Ayarları\'ndan "Sınav Hatırlatmaları"nın açık olduğunu kontrol et. Android ayarlarından uygulamaya bildirim izninin verildiğinden emin ol.',
        ),
        _Faq(
          q: 'Google ile giriş yaparken hata alıyorum.',
          a:
              'İnternet bağlantını kontrol et. Sorun devam ederse Google hesabını çıkış yapıp tekrar dene. Cihazında en az bir Google hesabının kayıtlı olması gerekir.',
        ),
      ],
    ),
  ];

  List<_Category> get _filtered {
    if (_query.isEmpty) return _faqs;
    final q = _query.toLowerCase();
    return _faqs
        .map((cat) => _Category(
              title: cat.title,
              icon: cat.icon,
              items: cat.items
                  .where((f) =>
                      f.q.toLowerCase().contains(q) ||
                      f.a.toLowerCase().contains(q))
                  .toList(),
            ))
        .where((cat) => cat.items.isNotEmpty)
        .toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(context)),
          SliverToBoxAdapter(child: _searchBar()),
          if (filtered.isEmpty)
            SliverToBoxAdapter(child: _emptyState())
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _categorySection(filtered[i]),
                childCount: filtered.length,
              ),
            ),
          SliverToBoxAdapter(child: _contactSection()),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Yardım & SSS',
            style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          hintText: 'Soru ara...',
          prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
          suffixIcon: _query.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                  child: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                )
              : null,
        ),
      ),
    );
  }

  Widget _categorySection(_Category cat) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Row(
              children: [
                Icon(cat.icon, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  cat.title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: cat.items.asMap().entries.map((e) {
                final isLast = e.key == cat.items.length - 1;
                return Column(
                  children: [
                    _faqTile(e.value),
                    if (!isLast)
                      const Divider(
                          height: 0,
                          thickness: 0.5,
                          color: AppColors.border,
                          indent: 16),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _faqTile(_Faq faq) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        childrenPadding:
            const EdgeInsets.only(left: 16, right: 16, bottom: 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textTertiary,
        title: Text(
          faq.q,
          style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary),
        ),
        children: [
          Text(
            faq.a,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded,
                size: 40, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              '"$_query" için sonuç bulunamadı',
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mail_outline_rounded,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sorunun hâlâ çözülmedi mi?',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryDark)),
                  SizedBox(height: 2),
                  Text('destek@sinifmate.app adresine yaz.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Category {
  final String title;
  final IconData icon;
  final List<_Faq> items;
  const _Category({required this.title, required this.icon, required this.items});
}

class _Faq {
  final String q;
  final String a;
  const _Faq({required this.q, required this.a});
}

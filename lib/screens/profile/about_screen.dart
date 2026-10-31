import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _version = '1.0.0';
  static const _build = '1';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(context)),
          SliverToBoxAdapter(child: _heroCard()),
          SliverToBoxAdapter(child: _featuresSection()),
          SliverToBoxAdapter(child: _legalSection(context)),
          SliverToBoxAdapter(child: _footer()),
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
              child:
                  const Icon(Icons.arrow_back, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Uygulama Hakkında',
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _heroCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.school_rounded,
                  color: AppColors.primary, size: 36),
            ),
            const SizedBox(height: 14),
            const Text(
              'SınıfMate',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Versiyon $_version ($_build)',
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Türkiye\'nin akıllı üniversite asistanı',
                style: TextStyle(
                    fontSize: 13,
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'SınıfMate, üniversite hayatını kolaylaştırmak için tasarlanmış bir öğrenci asistanıdır. '
              'Yapay zeka destekli öğrenme araçları, sınav takibi ve not yönetimiyle başarını bir adım ileri taşı.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featuresSection() {
    const features = [
      _Feature(Icons.auto_awesome_outlined, 'AI Asistan',
          'Gemini destekli serbest sohbet, çoktan seçmeli soru ve flashcard'),
      _Feature(Icons.calendar_today_outlined, 'Sınav Takibi',
          'Yaklaşan sınavları takip et, 1 gün önce hatırlatma al'),
      _Feature(Icons.description_outlined, 'Not Yönetimi',
          'Notlarını düzenle, AI ile özetle ve soru üret'),
      _Feature(Icons.calculate_outlined, 'GNO Hesaplama',
          'Dönem GNO\'nu ve AKTS durumunu takip et'),
      _Feature(Icons.people_outline, 'Topluluk',
          'Diğer öğrencilerle not ve kaynak paylaş'),
      _Feature(Icons.notifications_outlined, 'Akıllı Bildirimler',
          'Sınav hatırlatmaları ve önemli tarihleri kaçırma'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              'ÖZELLİKLER',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: features.asMap().entries.map((e) {
                final isLast = e.key == features.length - 1;
                return Column(
                  children: [
                    _featureTile(e.value),
                    if (!isLast)
                      const Divider(
                          height: 0,
                          thickness: 0.5,
                          color: AppColors.border,
                          indent: 56),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureTile(_Feature f) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(f.icon, size: 17, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(f.desc,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legalSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              'YASAL',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: [
                _legalRow(Icons.privacy_tip_outlined, 'Gizlilik Politikası',
                    context),
                const Divider(
                    height: 0,
                    thickness: 0.5,
                    color: AppColors.border,
                    indent: 46),
                _legalRow(Icons.gavel_outlined, 'Kullanım Koşulları', context),
                const Divider(
                    height: 0,
                    thickness: 0.5,
                    color: AppColors.border,
                    indent: 46),
                _legalRow(Icons.cookie_outlined, 'Çerez Politikası', context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legalRow(IconData icon, String label, BuildContext context) {
    return GestureDetector(
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('$label yakında eklenecek.'),
            duration: const Duration(seconds: 2)),
      ),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textPrimary)),
            const Spacer(),
            const Icon(Icons.chevron_right,
                size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.school_rounded,
                    color: AppColors.primary, size: 14),
              ),
              const SizedBox(width: 8),
              const Text(
                'SınıfMate',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '© ${DateTime.now().year} SınıfMate. Tüm hakları saklıdır.',
            style: const TextStyle(
                fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Türkiye\'deki üniversite öğrencileri için ❤️ ile yapıldı',
            style:
                TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _Feature {
  final IconData icon;
  final String title;
  final String desc;
  const _Feature(this.icon, this.title, this.desc);
}

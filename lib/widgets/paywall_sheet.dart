import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../services/firestore_service.dart';

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key});

  // true dönerse kullanıcı bonus kazandı → mesaj gönderilebilir
  static Future<bool> show(BuildContext context) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const PaywallSheet(),
    );
    return result ?? false;
  }

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  bool _loadingAd = false;

  Future<void> _watchAd() async {
    setState(() => _loadingAd = true);

    // Reklam simülasyonu — AdMob entegrasyonu buraya gelecek
    await Future.delayed(const Duration(seconds: 2));

    await FirestoreService.addAdBonus();

    if (mounted) {
      Navigator.pop(context, true); // bonus kazanıldı
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('+5 mesaj hakkı kazandın!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 36, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 24),

          // İkon
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.auto_awesome, color: AppColors.primary, size: 32),
          ),
          const SizedBox(height: 16),

          const Text('Günlük limit doldu',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text('Bugün 5 ücretsiz mesaj hakkını kullandın.\nDevam etmek için bir seçenek seç.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5)),
          const SizedBox(height: 28),

          // Reklam izle butonu
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loadingAd ? null : _watchAd,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _loadingAd
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                  : const Icon(Icons.play_circle_outline, color: AppColors.primary),
              label: Text(_loadingAd ? 'Reklam yükleniyor...' : 'Reklam İzle  (+5 mesaj)',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
            ),
          ),
          const SizedBox(height: 12),

          // Pro butonu
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context, false);
                _showProSheet(context);
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.workspace_premium_outlined, color: Colors.white),
              label: const Text('Pro\'ya Geç  — Sınırsız Kullanım',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
            ),
          ),
          const SizedBox(height: 12),

          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Şimdi değil', style: TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  void _showProSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4,
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFB800), Color(0xFFFF6B00)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.workspace_premium, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 16),
            const Text('SınıfMate Pro',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            const SizedBox(height: 20),
            _proFeature(Icons.all_inclusive, 'Sınırsız AI mesajı'),
            _proFeature(Icons.bolt_outlined, 'Öncelikli yanıt'),
            _proFeature(Icons.block, 'Reklamsız deneyim'),
            _proFeature(Icons.history, 'Sohbet geçmişi'),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pro satın alma yakında geliyor!')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: const Color(0xFFFFB800),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Aylık ₺X — Pro\'ya Geç',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _proFeature(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

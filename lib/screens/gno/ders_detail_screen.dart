import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../models/ders_model.dart';

class DersDetailScreen extends StatelessWidget {
  final DersModel ders;
  const DersDetailScreen({super.key, required this.ders});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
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
                Text(ders.name,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                Text('${ders.harfNotu} · ${ders.akts} AKTS',
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                _infoRow('Vize notu', ders.vizeNotu?.toString() ?? '—'),
                _infoRow('Final notu', ders.finalNotu?.toString() ?? 'Bekleniyor'),
                _infoRow('Dönem notu', ders.donemNotu?.toString() ?? '—'),
                _infoRow('Harf notu', ders.harfNotu, valueColor: MockData.harfColor(ders.harfNotu), valueSize: 16),
                _infoRow('AKTS', '${ders.akts}'),
                _infoRow('Katkı (not × AKTS)', ders.contribution.toStringAsFixed(1)),
                _minPassSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor, double valueSize = 13}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value,
              style: TextStyle(
                  fontSize: valueSize,
                  fontWeight: FontWeight.w500,
                  color: valueColor ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _minPassSection() {
    final minFinal = ders.minFinalForPass();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Geçmek için minimum final',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('DD almak için en az',
                    style: TextStyle(fontSize: 13, color: AppColors.primaryDark)),
                Text('$minFinal',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: AppColors.primary)),
              ],
            ),
          ),
          if (ders.finalNotu != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: const [
                  Icon(Icons.check_circle_outline, color: AppColors.green, size: 18),
                  SizedBox(width: 8),
                  Text('Final notu girildi, ders tamamlandı', style: TextStyle(fontSize: 12, color: AppColors.green)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

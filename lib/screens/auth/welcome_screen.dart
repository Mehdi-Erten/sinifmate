import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _step1 = false;
  bool _step2 = false;
  bool _step3 = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 600), () => setState(() => _step1 = true));
    Future.delayed(const Duration(milliseconds: 1200), () => setState(() => _step2 = true));
    Future.delayed(const Duration(milliseconds: 1800), () => setState(() => _step3 = true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, color: AppColors.primary, size: 40),
              ),
              const SizedBox(height: 20),
              const Text('Hoş geldin, Ahmet!',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              Text(
                'Dersler ve sınav tarihlerin yükleniyor.\nBirkaç saniye bekle...',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.6),
              ),
              const SizedBox(height: 28),
              _stepItem('7 ders bulundu', _step1, done: _step1),
              const SizedBox(height: 8),
              _stepItem('12 sınav tarihi eklendi', _step2, done: _step2),
              const SizedBox(height: 8),
              _stepItem('Topluluk yükleniyor...', _step3, done: false, loading: _step3),
              const SizedBox(height: 32),
              if (_step3)
                ElevatedButton(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/main', (_) => false),
                  child: const Text('Uygulamaya geç', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepItem(String text, bool visible, {bool done = false, bool loading = false}) {
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 400),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border, width: 0.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            if (loading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
              )
            else
              Icon(done ? Icons.check_rounded : Icons.radio_button_unchecked,
                  color: done ? AppColors.green : AppColors.textTertiary, size: 18),
            const SizedBox(width: 12),
            Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}

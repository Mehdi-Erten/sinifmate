import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/app_colors.dart';
import '../../services/auth_service.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signInWithEmail() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
      _showError('E-posta ve şifre giriniz.');
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.signInWithEmail(_emailController.text.trim(), _passwordController.text);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      _showError(_authError(e.code));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _loading = true);
    try {
      final cred = await AuthService.signInWithGoogle();
      if (cred == null && mounted) setState(() => _loading = false);
    } on FirebaseAuthException catch (e) {
      _showError(_authError(e.code));
      if (mounted) setState(() => _loading = false);
    }
  }

  void _forgotPassword() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Şifremi Unuttum',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            const Text('Şifrenizi nasıl sıfırlamak istersiniz?',
                style: TextStyle(
                    fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            _resetOption(
              sheetCtx: sheetCtx,
              icon: Icons.email_outlined,
              title: 'E-posta ile sıfırla',
              subtitle: 'Sıfırlama bağlantısı e-postana gönderilir',
              onTap: () {
                Navigator.pop(sheetCtx);
                _forgotByEmail();
              },
            ),
            const SizedBox(height: 10),
            _resetOption(
              sheetCtx: sheetCtx,
              icon: Icons.phone_outlined,
              title: 'Telefon numarası ile sıfırla',
              subtitle: 'SMS ile doğrulama kodu gönderilir',
              onTap: () {
                Navigator.pop(sheetCtx);
                _forgotByPhone();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _resetOption({
    required BuildContext sheetCtx,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.textTertiary, size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _forgotByEmail() async {
    final emailCtrl =
        TextEditingController(text: _emailController.text.trim());
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('E-posta ile Sıfırla',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('E-posta adresine şifre sıfırlama bağlantısı gönderilecek.',
                style:
                    TextStyle(fontSize: 13, color: Colors.grey[600], height: 1.4)),
            const SizedBox(height: 14),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'ornek@gmail.com'),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Gönder', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final email = emailCtrl.text.trim();
    if (email.isEmpty) { _showError('E-posta adresi giriniz.'); return; }
    try {
      await AuthService.sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Şifre sıfırlama e-postası gönderildi. Gelen kutunu kontrol et.'),
          duration: Duration(seconds: 4),
        ));
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.code == 'user-not-found'
          ? 'Bu e-posta ile kayıtlı hesap bulunamadı.'
          : 'Bir hata oluştu. Lütfen tekrar dene.');
    }
  }

  Future<void> _forgotByPhone() async {
    final phoneCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Telefon ile Sıfırla',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kayıtlı telefon numarana SMS kodu gönderilecek.',
                style:
                    TextStyle(fontSize: 13, color: Colors.grey[600], height: 1.4)),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: const Text('+90',
                      style: TextStyle(fontSize: 14)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    autofocus: true,
                    decoration: const InputDecoration(
                        hintText: '5XX XXX XX XX'),
                  ),
                ),
              ],
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal',
                style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Gönder', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final raw = phoneCtrl.text.trim().replaceAll(' ', '');
    if (raw.isEmpty) { _showError('Telefon numarası giriniz.'); return; }
    final phone = raw.startsWith('+')
        ? raw
        : '+90${raw.startsWith('0') ? raw.substring(1) : raw}';
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpScreen(phone: phone, mode: OtpMode.reset),
        ),
      );
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _authError(String code) {
    switch (code) {
      case 'user-not-found': return 'Bu e-posta ile kayıtlı hesap bulunamadı.';
      case 'wrong-password': return 'Şifre hatalı.';
      case 'invalid-email': return 'Geçersiz e-posta adresi.';
      case 'user-disabled': return 'Bu hesap devre dışı bırakılmış.';
      default: return 'Giriş yapılamadı. Lütfen tekrar dene.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _hero(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  _googleButton(),
                  const SizedBox(height: 16),
                  _divider(),
                  const SizedBox(height: 16),
                  _labeledField('E-posta', 'ornek@gmail.com', TextInputType.emailAddress, _emailController),
                  const SizedBox(height: 12),
                  _labeledField('Şifre', '••••••••', TextInputType.visiblePassword, _passwordController, obscure: true),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _forgotPassword,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Şifremi Unuttum?',
                          style: TextStyle(fontSize: 12, color: AppColors.primary)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _loading ? null : _signInWithEmail,
                    child: _loading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Giriş yap', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/register'),
                    child: const Text('Hesabın yok mu? Kayıt ol',
                        style: TextStyle(fontSize: 13, color: AppColors.primary)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 80, bottom: 32, left: 24, right: 24),
      color: AppColors.primary,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.school_outlined, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 16),
          const Text('SınıfMate', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Text('Türkiye\'nin akıllı üniversite asistanına\nhoş geldin',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }

  Widget _googleButton() {
    return OutlinedButton(
      onPressed: _loading ? null : _signInWithGoogle,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.border, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        minimumSize: const Size(double.infinity, 48),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 20, height: 20,
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
            child: const Icon(Icons.g_mobiledata, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          const Text('Google ile giriş yap',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _divider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border, thickness: 0.5)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('veya', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
        ),
        const Expanded(child: Divider(color: AppColors.border, thickness: 0.5)),
      ],
    );
  }

  Widget _labeledField(String label, String hint, TextInputType type, TextEditingController controller, {bool obscure = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: type,
          obscureText: obscure,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

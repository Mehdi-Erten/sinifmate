import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../services/auth_service.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _selectedUni;
  String? _selectedBolum;
  String? _selectedSinif;
  bool _hasPrep = false;
  bool _loading = false;

  // E-posta doğrulama durumu
  bool _sendingVerification = false;
  bool _checkingVerification = false;
  bool _verificationSent = false;
  String? _verifiedEmail; // hangi adres doğrulandıysa o
  int _resendSeconds = 0;
  Timer? _resendTimer;
  bool _registrationCompleted = false;

  List<String> get _gradeOptions =>
      MockData.gradeOptions(hasPrep: _hasPrep, department: _selectedBolum);

  bool get _emailLooksValid {
    final email = _emailController.text.trim();
    return RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(email);
  }

  bool get _isEmailVerified =>
      _verifiedEmail != null && _verifiedEmail == _emailController.text.trim();

  @override
  void dispose() {
    // Doğrulama için hesap açılıp kayıt tamamlanmadan çıkıldıysa oturumu kapat;
    // aksi halde profilsiz bir hesapla uygulamaya girilmiş olur.
    if (_verificationSent && !_registrationCompleted) {
      AuthService.signOut();
    }
    _resendTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) timer.cancel();
    });
  }

  Future<void> _sendVerification() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!_emailLooksValid) {
      _showError('Geçerli bir e-posta adresi gir.');
      return;
    }
    if (password.length < 6) {
      _showError('Doğrulama için önce şifreni gir (en az 6 karakter).');
      return;
    }

    setState(() => _sendingVerification = true);
    try {
      final alreadyVerified = await AuthService.sendEmailVerification(
          email: email, password: password);
      if (!mounted) return;

      if (alreadyVerified) {
        // Önceki denemede doğrulanmış — tekrar link göndermeye gerek yok
        setState(() => _verifiedEmail = email);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Bu adres zaten doğrulanmış.'),
            duration: Duration(seconds: 2)));
        return;
      }

      setState(() => _verificationSent = true);
      _startResendCountdown();
    } on FirebaseAuthException catch (e) {
      _showError(_authError(e.code));
    } finally {
      if (mounted) setState(() => _sendingVerification = false);
    }
  }

  Future<void> _checkVerification() async {
    setState(() => _checkingVerification = true);
    try {
      final verified = await AuthService.refreshEmailVerified();
      if (!mounted) return;
      if (verified) {
        _resendTimer?.cancel();
        setState(() => _verifiedEmail = _emailController.text.trim());
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('E-postan doğrulandı.'),
            duration: Duration(seconds: 2)));
      } else {
        _showError(
            'Henüz doğrulanmamış. E-postandaki linke tıklayıp tekrar dene.');
      }
    } on FirebaseAuthException catch (e) {
      _showError(_authError(e.code));
    } finally {
      if (mounted) setState(() => _checkingVerification = false);
    }
  }

  // E-posta değişirse doğrulama sıfırlanır
  void _onEmailChanged(String _) {
    if (_verificationSent || _verifiedEmail != null) {
      _resendTimer?.cancel();
      setState(() {
        _verificationSent = false;
        _verifiedEmail = null;
        _resendSeconds = 0;
      });
    } else {
      setState(() {}); // panelin görünürlüğünü tazele
    }
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final rawPhone = _phoneController.text.trim().replaceAll(' ', '');

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showError('Ad soyad, e-posta ve şifre zorunludur.');
      return;
    }
    if (rawPhone.isEmpty) {
      _showError('Telefon numarası zorunludur.');
      return;
    }
    if (_selectedUni == null || _selectedBolum == null || _selectedSinif == null) {
      _showError('Lütfen üniversite, bölüm ve sınıf bilgilerini seçin.');
      return;
    }
    if (password.length < 6) {
      _showError('Şifre en az 6 karakter olmalıdır.');
      return;
    }
    if (!_isEmailVerified) {
      _showError('Devam etmek için önce e-posta adresini doğrula.');
      return;
    }

    // Türkiye formatına çevir: 05XX → +905XX
    final phone = rawPhone.startsWith('+')
        ? rawPhone
        : '+90${rawPhone.startsWith('0') ? rawPhone.substring(1) : rawPhone}';

    setState(() => _loading = true);
    try {
      // Hesap doğrulama adımında oluşturuldu — burada profili tamamlıyoruz
      await AuthService.completeRegistration(
        displayName: name,
        university: _selectedUni!,
        department: _selectedBolum!,
        grade: _selectedSinif!,
        phone: phone,
      );
      _registrationCompleted = true;
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpScreen(phone: phone, mode: OtpMode.link),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      _showError(_authError(e.code));
    } catch (e) {
      _showError('Kayıt yapılamadı: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _authError(String code) {
    switch (code) {
      case 'email-already-in-use': return 'Bu e-posta adresi zaten kullanılıyor.';
      case 'invalid-email': return 'Geçersiz e-posta adresi.';
      case 'weak-password': return 'Şifre çok zayıf. Daha güçlü bir şifre seçin.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Bu e-posta kayıtlı ama şifre eşleşmiyor. Giriş ekranını dene.';
      case 'too-many-requests': return 'Çok fazla deneme yapıldı. Biraz bekle.';
      case 'network-request-failed': return 'İnternet bağlantını kontrol et.';
      case 'no-current-user': return 'Oturum bulunamadı. E-postanı tekrar doğrula.';
      default: return 'Kayıt yapılamadı. Lütfen tekrar dene.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _topBar(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _labeledField('Ad Soyad', 'Ahmet Yılmaz', TextInputType.name, _nameController),
                  const SizedBox(height: 12),
                  _labeledField('E-posta', 'ornek@gmail.com', TextInputType.emailAddress, _emailController,
                      onChanged: _onEmailChanged, readOnly: _isEmailVerified),
                  _emailVerifyPanel(),
                  const SizedBox(height: 12),
                  _labeledField('Şifre', 'En az 6 karakter', TextInputType.visiblePassword, _passwordController,
                      obscure: true, readOnly: _verificationSent || _isEmailVerified),
                  if (_verificationSent || _isEmailVerified)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                          'Hesap bu şifreyle oluşturuldu. Değiştirmek için e-postanı düzenle.',
                          style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                    ),
                  const SizedBox(height: 12),
                  _phoneField(),
                  const SizedBox(height: 20),
                  _sectionDivider('Üniversite bilgileri'),
                  const SizedBox(height: 16),
                  _labeledDropdown('Üniversite', MockData.universiteler, _selectedUni, (v) {
                    setState(() => _selectedUni = v);
                  }),
                  const SizedBox(height: 12),
                  _labeledDropdown('Bölüm', MockData.bolumler, _selectedBolum, groups: MockData.bolumlerByFakulte, (v) {
                    setState(() {
                      _selectedBolum = v;
                      _selectedSinif = null; // sınıf sıfırla
                    });
                  }),
                  const SizedBox(height: 4),
                  if (_selectedBolum != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${MockData.departmentDuration(_selectedBolum!)} yıllık program',
                        style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
                      ),
                    ),
                  const SizedBox(height: 8),
                  // Hazırlık checkbox
                  GestureDetector(
                    onTap: () => setState(() {
                      _hasPrep = !_hasPrep;
                      _selectedSinif = null;
                    }),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20, height: 20,
                          child: Checkbox(
                            value: _hasPrep,
                            onChanged: (v) => setState(() {
                              _hasPrep = v ?? false;
                              _selectedSinif = null;
                            }),
                            activeColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('Hazırlık sınıfım var',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _labeledDropdown('Sınıf', _gradeOptions, _selectedSinif,
                      (v) => setState(() => _selectedSinif = v)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _loading ? null : _register,
                    child: _loading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Kayıt ol', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Zaten hesabın var mı? Giriş yap',
                          style: TextStyle(fontSize: 13, color: AppColors.primary)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, bottom: 12, left: 16, right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              const Text('Hesap oluştur',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(3, (i) {
              return Expanded(
                child: Container(
                  height: 3,
                  margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i < 2
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1. Hesap bilgileri',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 10)),
              Text('2. Üniversite',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 10)),
              Text('3. Telefon doğrulama',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _phoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Telefon Numarası',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: const Text('+90',
                  style: TextStyle(
                      fontSize: 14, color: AppColors.textPrimary)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(hintText: '5XX XXX XX XX'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'SMS ile doğrulama kodu gönderilecek.',
          style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
        ),
      ],
    );
  }

  Widget _labeledField(String label, String hint, TextInputType type, TextEditingController controller,
      {bool obscure = false, ValueChanged<String>? onChanged, bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: type,
          obscureText: obscure,
          onChanged: onChanged,
          readOnly: readOnly,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: readOnly
                ? const Icon(Icons.lock_outline, size: 16, color: AppColors.textTertiary)
                : null,
          ),
        ),
      ],
    );
  }

  /// E-posta alanının hemen altındaki doğrulama bölümü.
  Widget _emailVerifyPanel() {
    if (!_emailLooksValid) return const SizedBox.shrink();

    // Doğrulandı
    if (_isEmailVerified) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.greenLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_rounded, size: 16, color: AppColors.green),
            SizedBox(width: 8),
            Expanded(
              child: Text('E-posta adresin doğrulandı',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.green)),
            ),
          ],
        ),
      );
    }

    // Henüz link gönderilmedi → "Doğrula" butonu
    if (!_verificationSent) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _sendingVerification ? null : _sendVerification,
            icon: _sendingVerification
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary))
                : const Icon(Icons.mark_email_read_outlined,
                    size: 16, color: AppColors.primary),
            label: Text(_sendingVerification ? 'Gönderiliyor...' : 'Doğrula',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary, width: 0.8),
              minimumSize: const Size(0, 42),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      );
    }

    // Link gönderildi → talimat + "Doğruladım" + tekrar gönder
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.email_outlined,
                  size: 16, color: AppColors.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_emailController.text.trim()} adresine doğrulama linki '
                  'gönderdik. Linke tıkladıktan sonra aşağıdaki butona bas.',
                  style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primaryDark,
                      height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _checkingVerification ? null : _checkVerification,
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 38)),
                  child: _checkingVerification
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Doğruladım',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w500)),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: (_resendSeconds > 0 || _sendingVerification)
                    ? null
                    : _sendVerification,
                child: Text(
                  _resendSeconds > 0
                      ? 'Tekrar (${_resendSeconds}s)'
                      : 'Tekrar gönder',
                  style: TextStyle(
                      fontSize: 12,
                      color: _resendSeconds > 0
                          ? AppColors.textTertiary
                          : AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('E-posta gelmediyse spam klasörünü kontrol et.',
              style: TextStyle(fontSize: 11, color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  Widget _labeledDropdown(String label, List<String> items, String? value, ValueChanged<String?> onChanged,
      {Map<String, List<String>>? groups}) {
    final bool searchable = items.length > 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        if (searchable)
          GestureDetector(
            onTap: () => _showSearchSheet(context, label, items, value, onChanged, groups: groups),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? '$label seç...',
                      style: TextStyle(
                        fontSize: 14,
                        color: value != null ? AppColors.textPrimary : AppColors.textTertiary,
                      ),
                    ),
                  ),
                  const Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                ],
              ),
            ),
          )
        else
          DropdownButtonFormField<String>(
            value: value,
            hint: Text('$label seç...'),
            decoration: const InputDecoration(),
            items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
            onChanged: onChanged,
          ),
      ],
    );
  }

  void _showSearchSheet(BuildContext context, String label, List<String> items, String? current,
      ValueChanged<String?> onChanged, {Map<String, List<String>>? groups}) {
    final searchCtrl = TextEditingController();
    List<String> filtered = List.from(items);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 36, height: 4,
                        decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: searchCtrl,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: '$label ara...',
                        prefixIcon: const Icon(Icons.search, size: 18),
                        suffixIcon: searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  searchCtrl.clear();
                                  setSheet(() => filtered = List.from(items));
                                })
                            : null,
                      ),
                      onChanged: (q) => setSheet(() {
                        filtered = q.isEmpty
                            ? List.from(items)
                            : items
                                .where((e) => e.toLowerCase().contains(q.toLowerCase()))
                                .toList();
                      }),
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 0, color: AppColors.border),
                  ],
                ),
              ),
              Expanded(
                child: (groups != null && searchCtrl.text.trim().isEmpty)
                    ? _groupedList(groups, current, scrollCtrl, (item) {
                        onChanged(item);
                        Navigator.pop(sheetCtx);
                      })
                    : filtered.isEmpty
                    ? const Center(
                        child: Text('Sonuç bulunamadı',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary)))
                    : ListView.separated(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(
                            height: 0,
                            thickness: 0.5,
                            color: AppColors.border,
                            indent: 16),
                        itemBuilder: (_, i) {
                          final item = filtered[i];
                          final selected = item == current;
                          return ListTile(
                            title: Text(item,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                    fontWeight: selected
                                        ? FontWeight.w500
                                        : FontWeight.normal)),
                            trailing: selected
                                ? const Icon(Icons.check,
                                    color: AppColors.primary, size: 18)
                                : null,
                            onTap: () {
                              onChanged(item);
                              Navigator.pop(sheetCtx);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fakülte başlıkları altında gruplanmış seçim listesi.
  Widget _groupedList(Map<String, List<String>> groups, String? current,
      ScrollController scrollCtrl, ValueChanged<String> onSelect) {
    // Başlık ve madde satırlarını tek listede topla
    final rows = <({bool isHeader, String text})>[];
    for (final entry in groups.entries) {
      rows.add((isHeader: true, text: entry.key));
      for (final item in entry.value) {
        rows.add((isHeader: false, text: item));
      }
    }

    return ListView.builder(
      controller: scrollCtrl,
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: rows.length,
      itemBuilder: (_, i) {
        final row = rows[i];
        if (row.isHeader) {
          return Container(
            width: double.infinity,
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Text(row.text.toUpperCase(),
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.5)),
          );
        }
        final selected = row.text == current;
        return Container(
          decoration: const BoxDecoration(
            border: Border(
                bottom: BorderSide(color: AppColors.border, width: 0.5)),
          ),
          child: ListTile(
            dense: true,
            title: Text(row.text,
                style: TextStyle(
                    fontSize: 13,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                    fontWeight:
                        selected ? FontWeight.w500 : FontWeight.normal)),
            trailing: selected
                ? const Icon(Icons.check, color: AppColors.primary, size: 18)
                : null,
            onTap: () => onSelect(row.text),
          ),
        );
      },
    );
  }

  Widget _sectionDivider(String label) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border, thickness: 0.5)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ),
        const Expanded(child: Divider(color: AppColors.border, thickness: 0.5)),
      ],
    );
  }
}

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_colors.dart';
import '../../services/auth_service.dart';

enum OtpMode { link, reset }

class OtpScreen extends StatefulWidget {
  final String phone;
  final OtpMode mode;

  const OtpScreen({super.key, required this.phone, required this.mode});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _ctrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());

  String? _verificationId;
  bool _sending = true;
  bool _verifying = false;
  bool _resending = false;
  int _resendSeconds = 60;
  Timer? _timer;

  // reset-mode için yeni şifre
  final _newPassCtrl = TextEditingController();
  final _newPassConfirmCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sendOtp();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) { c.dispose(); }
    for (final n in _nodes) { n.dispose(); }
    _newPassCtrl.dispose();
    _newPassConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp({bool resend = false}) async {
    if (resend) setState(() => _resending = true);

    await AuthService.sendOtp(
      phone: widget.phone,
      onCodeSent: (vid) {
        if (!mounted) return;
        setState(() {
          _verificationId = vid;
          _sending = false;
          _resending = false;
          _resendSeconds = 60;
        });
        _startTimer();
        if (resend) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Kod tekrar gönderildi.')));
        }
        _nodes.first.requestFocus();
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _sending = false;
          _resending = false;
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      },
      onAutoVerified: (credential) => _autoVerify(credential),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        if (_resendSeconds > 0) {
          _resendSeconds--;
        } else {
          t.cancel();
        }
      });
    });
  }

  Future<void> _autoVerify(PhoneAuthCredential credential) async {
    if (!mounted) return;
    setState(() => _verifying = true);
    try {
      if (widget.mode == OtpMode.link) {
        await AuthService.verifyOtpAndLinkPhone(
            verificationId: credential.verificationId!,
            smsCode: credential.smsCode!);
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (_) {
      if (mounted) setState(() => _verifying = false);
    }
  }

  String get _otpCode => _ctrls.map((c) => c.text).join();

  Future<void> _verify() async {
    final code = _otpCode;
    if (code.length < 6) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('6 haneli kodu girin.')));
      return;
    }
    if (_verificationId == null) return;

    if (widget.mode == OtpMode.reset) {
      _showNewPasswordSheet();
      return;
    }

    setState(() => _verifying = true);
    try {
      await AuthService.verifyOtpAndLinkPhone(
          verificationId: _verificationId!, smsCode: code);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _verifying = false);
      final msg = e.code == 'invalid-verification-code'
          ? 'Kod hatalı. Tekrar dene.'
          : e.message ?? 'Doğrulama başarısız.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  void _showNewPasswordSheet() {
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
            const Text('Yeni Şifre Belirle',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            _passField('Yeni şifre', _newPassCtrl),
            const SizedBox(height: 12),
            _passField('Şifreyi onayla', _newPassConfirmCtrl),
            const SizedBox(height: 20),
            StatefulBuilder(builder: (ctx, setLocal) {
              bool loading = false;
              return ElevatedButton(
                onPressed: () async {
                  if (loading) return;
                  final p1 = _newPassCtrl.text;
                  final p2 = _newPassConfirmCtrl.text;
                  if (p1.length < 6) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Şifre en az 6 karakter olmalı.')));
                    return;
                  }
                  if (p1 != p2) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Şifreler eşleşmiyor.')));
                    return;
                  }
                  setLocal(() => loading = true);
                  try {
                    await AuthService.verifyOtpAndResetPassword(
                      verificationId: _verificationId!,
                      smsCode: _otpCode,
                      newPassword: p1,
                    );
                    if (!mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    messenger.showSnackBar(
                        const SnackBar(content: Text('Şifre güncellendi!')));
                  } on FirebaseAuthException catch (e) {
                    setLocal(() => loading = false);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(e.message ?? 'İşlem başarısız.')));
                  }
                },
                child: const Text('Şifreyi Güncelle'),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _passField(String hint, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      obscureText: true,
      decoration: InputDecoration(
        hintText: hint,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border, width: 0.5)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border, width: 0.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _header(),
          Expanded(
            child: _sending
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.sms_outlined,
                              size: 32, color: AppColors.primary),
                        ),
                        const SizedBox(height: 20),
                        const Text('Doğrulama Kodu',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 8),
                        Text(
                          '${widget.phone} numarasına\n6 haneli kod gönderildi.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.5),
                        ),
                        const SizedBox(height: 32),
                        _otpBoxes(),
                        const SizedBox(height: 32),
                        if (_verifying)
                          const CircularProgressIndicator()
                        else
                          ElevatedButton(
                            onPressed: _otpCode.length == 6 ? _verify : null,
                            child: Text(widget.mode == OtpMode.link
                                ? 'Doğrula ve Devam Et'
                                : 'Kodu Onayla'),
                          ),
                        const SizedBox(height: 20),
                        _resendRow(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      color: AppColors.primary,
      padding:
          const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.arrow_back,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          const Text('Telefon Doğrulama',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _otpBoxes() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) {
        return Container(
          width: 44,
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _nodes[i].hasFocus
                  ? AppColors.primary
                  : AppColors.border,
              width: _nodes[i].hasFocus ? 1.5 : 0.5,
            ),
          ),
          child: TextField(
            controller: _ctrls[i],
            focusNode: _nodes[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
            onChanged: (v) {
              if (v.length == 1 && i < 5) {
                _nodes[i + 1].requestFocus();
              }
              if (v.isEmpty && i > 0) {
                _nodes[i - 1].requestFocus();
              }
              setState(() {});
              if (_otpCode.length == 6) {
                FocusScope.of(context).unfocus();
              }
            },
          ),
        );
      }),
    );
  }

  Widget _resendRow() {
    if (_resending) {
      return const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_resendSeconds > 0) {
      return Text(
        '$_resendSeconds saniye sonra tekrar gönder',
        style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
      );
    }
    return TextButton(
      onPressed: () => _sendOtp(resend: true),
      child: const Text('Kodu tekrar gönder',
          style: TextStyle(fontSize: 13, color: AppColors.primary)),
    );
  }
}

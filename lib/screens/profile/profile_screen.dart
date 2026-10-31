import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import 'help_screen.dart';
import 'about_screen.dart';
import '../../services/theme_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _userData;
  bool _loadingData = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final data = await AuthService.getUserData();
    if (mounted) setState(() { _userData = data; _loadingData = false; });
  }

  String get _displayName =>
      AuthService.currentUser?.displayName ?? _userData?['displayName'] ?? '—';
  String get _email => AuthService.currentUser?.email ?? '—';
  String get _university => _userData?['university'] ?? '—';
  String get _department => _userData?['department'] ?? '—';
  String get _grade => _userData?['grade'] ?? '—';

  @override
  Widget build(BuildContext context) {
    final gno = MockData.gno;
    final totalAkts = MockData.dersler.fold<int>(0, (s, d) => s + d.akts);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(context, gno, totalAkts)),
          SliverToBoxAdapter(child: _infoSection()),
          SliverToBoxAdapter(child: _actionsSection(context)),
          SliverToBoxAdapter(child: _dangerSection(context)),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, double gno, int totalAkts) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 24),
      child: Column(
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
              const Spacer(),
              GestureDetector(
                onTap: () => _showEditProfile(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.edit_outlined, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Düzenle', style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
            ),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 12),
          _loadingData
              ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text(_displayName,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(_email,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
          const SizedBox(height: 16),
          if (!_loadingData)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _heroBadge(Icons.school_outlined, _university),
                _heroBadge(Icons.code_outlined, _department),
                _heroBadge(Icons.looks_3_outlined, _grade),
              ],
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statBadge(gno.toStringAsFixed(2), 'GNO'),
              _dividerV(),
              _statBadge('$totalAkts', 'AKTS'),
              _dividerV(),
              _statBadge('${MockData.notes.length}', 'Not'),
              _dividerV(),
              _statBadge('%87', 'Devam'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 11),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String val, String label) {
    return Column(
      children: [
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
      ],
    );
  }

  Widget _dividerV() {
    return Container(width: 0.5, height: 32, color: Colors.white.withValues(alpha: 0.3));
  }

  Widget _infoSection() {
    return _section('Hesap Bilgileri', [
      _infoRow(Icons.person_outline, 'Ad Soyad', _displayName),
      _infoRow(Icons.email_outlined, 'E-posta', _email),
      _infoRow(Icons.school_outlined, 'Üniversite', _university),
      _infoRow(Icons.code_outlined, 'Bölüm', _department),
      _infoRow(Icons.looks_3_outlined, 'Sınıf', _grade),
    ]);
  }

  Widget _actionsSection(BuildContext context) {
    return _section('Ayarlar', [
      _actionRow(context, Icons.notifications_outlined, 'Bildirim Ayarları', AppColors.textPrimary, () {
        _showNotificationSettings(context);
      }),
      if (AuthService.isEmailUser)
        _actionRow(context, Icons.lock_outline, 'Şifre Değiştir', AppColors.textPrimary, () {
          _showChangePassword(context);
        }),
      _actionRow(context, Icons.palette_outlined, 'Tema', AppColors.textPrimary, () {
        _showThemeSettings(context);
      }),
      _actionRow(context, Icons.help_outline, 'Yardım & SSS', AppColors.textPrimary, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()));
      }),
      _actionRow(context, Icons.info_outline, 'Uygulama Hakkında', AppColors.textPrimary, () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
      }),
    ]);
  }

  Widget _dangerSection(BuildContext context) {
    return _section('', [
      _actionRow(context, Icons.logout_rounded, 'Çıkış Yap', AppColors.red, () {
        _showLogoutDialog(context);
      }),
      _actionRow(context, Icons.delete_outline_rounded, 'Hesabı Sil', AppColors.red, () {
        _showDeleteAccountDialog(context);
      }),
    ]);
  }

  Widget _section(String title, List<Widget> rows) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 2),
              child: Text(title.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary, letterSpacing: 0.5)),
            ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: rows.asMap().entries.map((e) {
                return Column(
                  children: [
                    e.value,
                    if (e.key < rows.length - 1)
                      const Divider(height: 0, thickness: 0.5, color: AppColors.border, indent: 46),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const Spacer(),
          Text(value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _actionRow(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontSize: 13, color: color)),
            const Spacer(),
            Icon(Icons.chevron_right, size: 18, color: color.withValues(alpha: 0.4)),
          ],
        ),
      ),
    );
  }

  void _showEditProfile(BuildContext context) {
    final nameCtrl = TextEditingController(text: _displayName);
    String selUni = _university == '—' ? '' : _university;
    String selBolum = _department == '—' ? '' : _department;
    String selSinif = _grade == '—' ? '' : _grade;
    bool hasPrep = selSinif.contains('Hazırlık');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final gradeOpts = MockData.gradeOptions(
            hasPrep: hasPrep,
            department: selBolum.isEmpty ? null : selBolum,
          );
          if (selSinif.isNotEmpty && !gradeOpts.contains(selSinif)) {
            selSinif = gradeOpts.isNotEmpty ? gradeOpts.first : '';
          }

          void openPicker(String title, List<String> items, String current, void Function(String) onPick) {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              builder: (_) {
                String q = '';
                return StatefulBuilder(
                  builder: (sCtx, setS) {
                    final filtered = q.isEmpty
                        ? items
                        : items.where((i) => i.toLowerCase().contains(q.toLowerCase())).toList();
                    return Padding(
                      padding: EdgeInsets.only(bottom: MediaQuery.of(sCtx).viewInsets.bottom),
                      child: SizedBox(
                        height: MediaQuery.of(sCtx).size.height * 0.62,
                        child: Column(
                          children: [
                            const SizedBox(height: 14),
                            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: TextField(
                                autofocus: true,
                                decoration: const InputDecoration(
                                  hintText: 'Ara...',
                                  prefixIcon: Icon(Icons.search, size: 18),
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                                onChanged: (v) => setS(() => q = v),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (_, i) => ListTile(
                                  dense: true,
                                  title: Text(filtered[i], style: const TextStyle(fontSize: 13)),
                                  selected: filtered[i] == current,
                                  selectedTileColor: AppColors.primaryLight,
                                  onTap: () {
                                    Navigator.pop(sCtx);
                                    onPick(filtered[i]);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          }

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Profili Düzenle',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  const SizedBox(height: 20),

                  _editField('Ad Soyad', nameCtrl),
                  const SizedBox(height: 16),

                  _fieldLabel('Üniversite'),
                  const SizedBox(height: 6),
                  _pickerTile(selUni.isEmpty ? 'Seçiniz' : selUni, () {
                    openPicker('Üniversite', MockData.universiteler, selUni, (v) {
                      setSheet(() => selUni = v);
                    });
                  }),
                  const SizedBox(height: 16),

                  _fieldLabel('Bölüm'),
                  const SizedBox(height: 6),
                  _pickerTile(selBolum.isEmpty ? 'Seçiniz' : selBolum, () {
                    openPicker('Bölüm', MockData.bolumler, selBolum, (v) {
                      setSheet(() { selBolum = v; selSinif = ''; });
                    });
                  }),
                  const SizedBox(height: 12),

                  if (selBolum.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () => setSheet(() { hasPrep = !hasPrep; selSinif = ''; }),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: hasPrep,
                              onChanged: (v) => setSheet(() { hasPrep = v ?? false; selSinif = ''; }),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('Hazırlık okudum / okuyorum',
                              style: TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  _fieldLabel('Sınıf'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: gradeOpts.map((g) {
                      final sel = g == selSinif;
                      return GestureDetector(
                        onTap: () => setSheet(() => selSinif = g),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? AppColors.primary : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: sel ? AppColors.primary : AppColors.border),
                          ),
                          child: Text(g,
                              style: TextStyle(
                                fontSize: 12,
                                color: sel ? Colors.white : AppColors.textPrimary,
                                fontWeight: sel ? FontWeight.w500 : FontWeight.normal,
                              )),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(sheetCtx);
                      await AuthService.currentUser?.updateDisplayName(nameCtrl.text.trim());
                      await AuthService.updateUserInfo(
                        university: selUni,
                        department: selBolum,
                        grade: selSinif,
                      );
                      await _loadUserData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profil güncellendi'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    child: const Text('Kaydet'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary));
  }

  Widget _pickerTile(String value, VoidCallback onTap) {
    final empty = value == 'Seçiniz';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(value,
                  style: TextStyle(
                    fontSize: 13,
                    color: empty ? AppColors.textSecondary : AppColors.textPrimary,
                  )),
            ),
            const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _editField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(controller: controller, decoration: const InputDecoration()),
      ],
    );
  }

  void _showChangePassword(BuildContext context) {
    final currentPwCtrl = TextEditingController();
    final newPwCtrl = TextEditingController();
    final confirmPwCtrl = TextEditingController();

    bool loading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Şifre Değiştir',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  const SizedBox(height: 16),
                  _pwFieldControlled('Mevcut şifre', currentPwCtrl),
                  const SizedBox(height: 12),
                  _pwFieldControlled('Yeni şifre', newPwCtrl),
                  const SizedBox(height: 12),
                  _pwFieldControlled('Yeni şifre (tekrar)', confirmPwCtrl),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: loading
                        ? null
                        : () async {
                            final current = currentPwCtrl.text;
                            final pw = newPwCtrl.text;
                            final confirm = confirmPwCtrl.text;

                            if (current.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Mevcut şifreni gir.')));
                              return;
                            }
                            if (pw.isEmpty || pw.length < 6) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Yeni şifre en az 6 karakter olmalıdır.')));
                              return;
                            }
                            if (pw != confirm) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Şifreler eşleşmiyor.')));
                              return;
                            }

                            setSheet(() => loading = true);
                            try {
                              await AuthService.changePassword(current, pw);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Şifre güncellendi'),
                                    duration: Duration(seconds: 2),
                                  ));
                              }
                            } on FirebaseAuthException catch (e) {
                              setSheet(() => loading = false);
                              if (context.mounted) {
                                final msg = (e.code == 'wrong-password' || e.code == 'invalid-credential')
                                    ? 'Mevcut şifre hatalı.'
                                    : 'Şifre güncellenemedi. Tekrar dene.';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(msg)));
                              }
                            }
                          },
                    child: loading
                        ? const SizedBox(height: 20, width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Güncelle'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _pwFieldControlled(String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(hint,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        const SizedBox(height: 6),
        TextField(controller: controller, obscureText: true, decoration: const InputDecoration(hintText: '••••••••')),
      ],
    );
  }

  void _showThemeSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeService.themeMode,
        builder: (ctx, current, _) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tema',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 16),
                _themeOption(sheetCtx, '☀️  Açık', ThemeMode.light, current),
                const SizedBox(height: 8),
                _themeOption(sheetCtx, '🌙  Koyu', ThemeMode.dark, current),
                const SizedBox(height: 8),
                _themeOption(sheetCtx, '📱  Sistem', ThemeMode.system, current),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _themeOption(
      BuildContext sheetCtx, String label, ThemeMode mode, ThemeMode current) {
    final selected = current == mode;
    return GestureDetector(
      onTap: () async {
        await ThemeService.setTheme(mode);
        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Text(label,
                style: TextStyle(
                  fontSize: 14,
                  color: selected ? AppColors.primary : AppColors.textPrimary,
                  fontWeight:
                      selected ? FontWeight.w500 : FontWeight.normal,
                )),
            const Spacer(),
            if (selected)
              const Icon(Icons.check_rounded,
                  size: 18, color: AppColors.primary),
          ],
        ),
      ),
    );
  }

  void _showNotificationSettings(BuildContext context) async {
    bool enabled = await NotificationService.isEnabled();
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final upcomingExams = MockData.exams
              .where((e) => e.date.isAfter(DateTime.now()))
              .toList();

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bildirim Ayarları',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.calendar_today_outlined,
                          color: AppColors.primary, size: 18),
                    ),
                    title: const Text('Sınav Hatırlatmaları',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w500)),
                    subtitle: const Text(
                        'Sınavlardan 1 gün önce saat 09:00\'da bildirim',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                    trailing: Switch(
                      value: enabled,
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) async {
                        if (val) {
                          final granted =
                              await NotificationService.requestPermission();
                          if (!granted) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Bildirim izni gerekiyor. Ayarlardan izin ver.'),
                                ),
                              );
                            }
                            return;
                          }
                          await NotificationService.scheduleAllExams(upcomingExams);
                        } else {
                          await NotificationService.cancelAll();
                        }
                        await NotificationService.setEnabled(val);
                        setSheet(() => enabled = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      enabled ? Icons.check_circle_outline : Icons.info_outline,
                      size: 14,
                      color: enabled ? AppColors.primary : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      enabled
                          ? '${upcomingExams.length} yaklaşan sınav için hatırlatma ayarlandı'
                          : 'Bildirimler kapalı',
                      style: TextStyle(
                        fontSize: 12,
                        color: enabled
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }


  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Çıkış Yap', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        content: const Text('Hesabından çıkış yapmak istediğine emin misin?',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthService.signOut();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
            child: const Text('Çıkış Yap', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hesabı Sil', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        content: const Text(
          'Bu işlem geri alınamaz. Tüm notların, sınav takvimlerin ve verilerin silinecek.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await AuthService.deleteAccount();
                if (context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              } on FirebaseAuthException catch (e) {
                if (!context.mounted) return;
                if (e.code == 'requires-recent-login') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Güvenlik için yeniden giriş yapman gerekiyor. '
                          'Giriş yaptıktan sonra tekrar Hesabı Sil\'e bas.'),
                      duration: Duration(seconds: 4),
                    ),
                  );
                  await AuthService.signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Hesap silinirken hata oluştu.')),
                  );
                }
              }
            },
            child: const Text('Hesabı Sil', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

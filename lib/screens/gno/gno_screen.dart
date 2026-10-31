import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../models/ders_model.dart';
import '../../services/gemini_service.dart';
import 'ders_detail_screen.dart';

class GnoScreen extends StatefulWidget {
  const GnoScreen({super.key});

  @override
  State<GnoScreen> createState() => _GnoScreenState();
}

class _GnoScreenState extends State<GnoScreen> {
  late List<DersModel> _dersler;
  double _hedefGno = 3.50;
  bool _analyzing = false;

  @override
  void initState() {
    super.initState();
    _dersler = List.from(MockData.dersler);
  }

  double get _gno {
    final totalAkts = _dersler.fold<int>(0, (s, d) => s + d.akts);
    if (totalAkts == 0) return 0.0;
    return _dersler.fold<double>(0, (s, d) => s + d.contribution) / totalAkts;
  }

  static (String, double) _donemToHarf(int donem) {
    if (donem >= 90) return ('AA', 4.0);
    if (donem >= 85) return ('BA', 3.5);
    if (donem >= 77) return ('BB', 3.0);
    if (donem >= 70) return ('CB', 2.5);
    if (donem >= 60) return ('CC', 2.0);
    if (donem >= 55) return ('DC', 1.5);
    if (donem >= 50) return ('DD', 1.0);
    if (donem >= 45) return ('FD', 0.5);
    return ('FF', 0.0);
  }

  static (String, double) _harfToPuan(String harf) => switch (harf) {
        'AA' => ('AA', 4.0),
        'BA' => ('BA', 3.5),
        'BB' => ('BB', 3.0),
        'CB' => ('CB', 2.5),
        'CC' => ('CC', 2.0),
        'DC' => ('DC', 1.5),
        'DD' => ('DD', 1.0),
        'FD' => ('FD', 0.5),
        _ => ('FF', 0.0),
      };

  Future<void> _pickAndAnalyzeImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _analyzing = true);
    try {
      final bytes = await picked.readAsBytes();
      final mime = picked.name.endsWith('.png') ? 'image/png' : 'image/jpeg';
      final results = await GeminiService.analyzeGradeScreenshot(bytes, mime);
      if (!mounted) return;
      setState(() => _analyzing = false);

      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Görüntüde not dökümü bulunamadı.')),
        );
        return;
      }
      _showConfirmDersler(results);
    } catch (_) {
      if (mounted) {
        setState(() => _analyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Görüntü analiz edilirken hata oluştu.')),
        );
      }
    }
  }

  void _showConfirmDersler(List<Map<String, dynamic>> parsed) {
    final selected = List<bool>.filled(parsed.length, true);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final count = selected.where((v) => v).length;
          return DraggableScrollableSheet(
            initialChildSize: 0.75,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          const Text('Bulunan Dersler',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary)),
                          const Spacer(),
                          Text('${parsed.length} ders',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: AppColors.amberLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 14, color: AppColors.amber),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Notları kontrol et, AI yanılabilir.',
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.amber),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 0, color: AppColors.border),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    itemCount: parsed.length,
                    separatorBuilder: (_, __) => const Divider(
                        height: 16,
                        color: AppColors.border,
                        thickness: 0.5),
                    itemBuilder: (_, i) {
                      final d = parsed[i];
                      final harf = d['harfNotu'] as String? ?? '—';
                      return GestureDetector(
                        onTap: () =>
                            setSheet(() => selected[i] = !selected[i]),
                        child: Row(
                          children: [
                            Checkbox(
                              value: selected[i],
                              onChanged: (v) =>
                                  setSheet(() => selected[i] = v ?? false),
                              activeColor: AppColors.primary,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    d['name'] as String? ?? '—',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textPrimary),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'AKTS: ${d['akts'] ?? '?'} · '
                                    'Vize: ${d['vizeNotu'] ?? '—'} · '
                                    'Final: ${d['finalNotu'] ?? '—'}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Text(harf,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: MockData.harfColor(harf))),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: ElevatedButton(
                    onPressed: count == 0
                        ? null
                        : () {
                            final toAdd = <DersModel>[];
                            for (var i = 0; i < parsed.length; i++) {
                              if (!selected[i]) continue;
                              final d = parsed[i];
                              final harf = d['harfNotu'] as String? ?? 'FF';
                              final (_, puan) = _harfToPuan(harf);
                              toAdd.add(DersModel(
                                id: '${DateTime.now().millisecondsSinceEpoch}_$i',
                                name: d['name'] as String? ?? 'Bilinmiyor',
                                akts: (d['akts'] as num?)?.toInt() ?? 3,
                                harfNotu: harf,
                                harfPuani: puan,
                                vizeNotu:
                                    (d['vizeNotu'] as num?)?.toInt(),
                                finalNotu:
                                    (d['finalNotu'] as num?)?.toInt(),
                              ));
                            }
                            Navigator.pop(sheetCtx);
                            setState(() => _dersler.addAll(toAdd));
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  '${toAdd.length} ders eklendi.'),
                            ));
                          },
                    child: Text(count == 0 ? 'Seçim yap' : '$count ders ekle'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDersEkle() {
    final nameCtrl = TextEditingController();
    final vizeCtrl = TextEditingController();
    final finalCtrl = TextEditingController();
    int akts = 3;
    String? selectedHarf;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final vize = int.tryParse(vizeCtrl.text);
          final fin = int.tryParse(finalCtrl.text);
          final bothEntered = vize != null && fin != null;
          final donem = bothEntered
              ? (vize * 0.4 + fin * 0.6).round()
              : null;
          final (previewHarf, _) =
              donem != null ? _donemToHarf(donem) : ('', 0.0);
          final effectiveHarf =
              donem != null ? previewHarf : selectedHarf;

          const harfler = [
            'AA', 'BA', 'BB', 'CB', 'CC', 'DC', 'DD', 'FD', 'FF'
          ];
          final canAdd =
              nameCtrl.text.trim().isNotEmpty && effectiveHarf != null && effectiveHarf.isNotEmpty;

          return Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Ders Ekle',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 20),

                  // Ders adı
                  _label('Ders Adı'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setSheet(() {}),
                    decoration:
                        const InputDecoration(hintText: 'örn. Veri Yapıları'),
                  ),
                  const SizedBox(height: 16),

                  // AKTS stepper
                  Row(
                    children: [
                      const Expanded(
                          child: Text('AKTS',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary))),
                      _stepperBtn(Icons.remove, () {
                        if (akts > 1) setSheet(() => akts--);
                      }),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('$akts',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary)),
                      ),
                      _stepperBtn(Icons.add, () {
                        if (akts < 12) setSheet(() => akts++);
                      }),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Vize & Final
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Vize (0-100)'),
                            const SizedBox(height: 6),
                            TextField(
                              controller: vizeCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                _MaxValueFormatter(100),
                              ],
                              onChanged: (_) => setSheet(() {}),
                              decoration:
                                  const InputDecoration(hintText: '—'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Final (0-100)'),
                            const SizedBox(height: 6),
                            TextField(
              controller: finalCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                _MaxValueFormatter(100),
                              ],
                              onChanged: (_) => setSheet(() {}),
                              decoration:
                                  const InputDecoration(hintText: '—'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Oto hesap önizlemesi
                  if (bothEntered) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Dönem notu',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.primaryDark)),
                              Text('$donem',
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primaryDark)),
                            ],
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Harf notu',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.primaryDark)),
                              Text(previewHarf,
                                  style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Manuel harf notu seçici
                    _label('Harf Notu'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: harfler.map((h) {
                        final sel = h == selectedHarf;
                        return GestureDetector(
                          onTap: () => setSheet(() => selectedHarf = h),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: sel
                                      ? AppColors.primary
                                      : AppColors.border),
                            ),
                            child: Text(h,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: sel
                                        ? FontWeight.w500
                                        : FontWeight.normal,
                                    color: sel
                                        ? Colors.white
                                        : AppColors.textPrimary)),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: canAdd
                        ? () {
                            final (harf, puan) = donem != null
                                ? _donemToHarf(donem)
                                : _harfToPuan(selectedHarf!);
                            final yeniDers = DersModel(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              name: nameCtrl.text.trim(),
                              akts: akts,
                              harfNotu: harf,
                              harfPuani: puan,
                              vizeNotu: vize,
                              finalNotu: fin,
                            );
                            Navigator.pop(sheetCtx);
                            setState(() => _dersler.add(yeniDers));
                          }
                        : null,
                    child: const Text('Ekle'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary));

  Widget _stepperBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Icon(icon, size: 16, color: AppColors.textSecondary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gno = _gno;
    final aaCount =
        _dersler.where((d) => d.harfNotu == 'AA' || d.harfNotu == 'BA').length;
    final riskCount = _dersler.where((d) => d.harfPuani < 2.0).length;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _heroSection(gno)),
          SliverToBoxAdapter(child: _quickStats(aaCount, riskCount)),
          SliverToBoxAdapter(child: _derslerHeader()),
          if (_dersler.isEmpty)
            SliverToBoxAdapter(child: _emptyDersler())
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) =>
                    _dersItem(context, _dersler[i], i < _dersler.length - 1),
                childCount: _dersler.length,
              ),
            ),
          SliverToBoxAdapter(child: _simulator()),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _heroSection(double gno) {
    final totalAkts = _dersler.fold<int>(0, (s, d) => s + d.akts);
    final gnoLabel = gno >= 3.5
        ? 'Onur öğrencisi'
        : gno >= 3.0
            ? 'BB üstü'
            : gno >= 2.0
                ? 'Geçer'
                : 'Risk altında';

    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, bottom: 20),
      child: Column(
        children: [
          const Text('GNO Hesaplayıcı',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 16),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(gno.toStringAsFixed(2),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w500)),
                Text('GNO',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              _heroBadge(gnoLabel),
              _heroBadge('$totalAkts AKTS'),
              _heroBadge('${_dersler.length} ders'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child:
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }

  Widget _quickStats(int aaCount, int riskCount) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
              child: _statCard(
                  '$aaCount', 'AA / BA aldığım', AppColors.green, AppColors.greenLight)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard(
                  '$riskCount', 'Risk altındaki', AppColors.red, AppColors.redLight)),
        ],
      ),
    );
  }

  Widget _statCard(String val, String label, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(val,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w500, color: fg)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: fg.withValues(alpha: 0.8))),
        ],
      ),
    );
  }

  Widget _derslerHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('BU DÖNEM DERSLERİ',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5)),
          Row(
            children: [
              GestureDetector(
                onTap: _analyzing ? null : _pickAndAnalyzeImage,
                child: _analyzing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.primary),
                      )
                    : const Row(
                        children: [
                          Icon(Icons.image_outlined,
                              size: 14, color: AppColors.primary),
                          SizedBox(width: 2),
                          Text('Ekran görüntüsü',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: _showDersEkle,
                child: const Row(
                  children: [
                    Icon(Icons.add, size: 14, color: AppColors.primary),
                    SizedBox(width: 2),
                    Text('Ders ekle',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyDersler() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          const Icon(Icons.school_outlined,
              size: 36, color: AppColors.textTertiary),
          const SizedBox(height: 10),
          const Text('Henüz ders eklenmedi',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: _showDersEkle,
            child: const Text('+ İlk dersi ekle',
                style: TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _dersItem(BuildContext context, DersModel ders, bool showDivider) {
    return Dismissible(
      key: Key(ders.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.redLight,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.red, size: 22),
      ),
      onDismissed: (_) =>
          setState(() => _dersler.removeWhere((d) => d.id == ders.id)),
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => DersDetailScreen(ders: ders))),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ders.name,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 3),
                          Text(
                            'Vize: ${ders.vizeNotu ?? '—'} · Final: ${ders.finalNotu?.toString() ?? 'bekleniyor'}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(ders.harfNotu,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color:
                                    MockData.harfColor(ders.harfNotu))),
                        Text('${ders.akts} AKTS',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textTertiary)),
                      ],
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right,
                        color: AppColors.textTertiary, size: 18),
                  ],
                ),
              ),
              if (showDivider)
                const Divider(
                    height: 0,
                    thickness: 0.5,
                    color: AppColors.border,
                    indent: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _simulator() {
    if (_dersler.isEmpty) return const SizedBox.shrink();
    final pending =
        _dersler.where((d) => d.finalNotu == null).toList();
    if (pending.isEmpty) return const SizedBox.shrink();

    final target = pending.first;
    final totalAkts = _dersler.fold<int>(0, (s, d) => s + d.akts);
    final currentContrib = _dersler.fold<double>(0, (s, d) => s + d.contribution);
    final neededContrib = _hedefGno * totalAkts - currentContrib;
    final neededPuan = neededContrib / target.akts;
    final neededHarf = _puanToHarf(neededPuan);

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Hedef GNO simülatörü',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Hedef GNO',
                  style: TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
              Row(
                children: [
                  _stepperBtn(Icons.remove, () {
                    setState(() =>
                        _hedefGno = (_hedefGno - 0.05).clamp(1.0, 4.0));
                  }),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(_hedefGno.toStringAsFixed(2),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary)),
                  ),
                  _stepperBtn(Icons.add, () {
                    setState(() =>
                        _hedefGno = (_hedefGno + 0.05).clamp(1.0, 4.0));
                  }),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text('${target.name} finalinde en az',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.primaryDark)),
                ),
                Text(neededHarf,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _puanToHarf(double puan) {
    if (puan <= 1.0) return 'AA';
    if (puan <= 1.5) return 'BA';
    if (puan <= 2.0) return 'BB';
    if (puan <= 2.5) return 'CB';
    if (puan <= 3.0) return 'CC';
    if (puan <= 3.5) return 'DC';
    return 'DD';
  }
}

class _MaxValueFormatter extends TextInputFormatter {
  final int max;
  const _MaxValueFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    if (next.text.isEmpty) return next;
    final val = int.tryParse(next.text);
    if (val == null || val > max) return old;
    return next;
  }
}

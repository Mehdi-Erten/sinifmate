import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../models/exam_model.dart';
import '../../services/auth_service.dart';
import '../../services/gemini_service.dart';
import 'exam_detail_screen.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  late List<ExamModel> _exams;
  bool _searching = false;
  bool _analyzing = false;
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _exams = List.from(MockData.exams);
    _loadUser();
  }

  Future<void> _loadUser() async {
    final data = await AuthService.getUserData();
    if (mounted) setState(() => _userData = data);
  }

  List<ExamModel> _eventsForDay(DateTime day) =>
      _exams.where((e) => isSameDay(e.date, day)).toList();

  Future<void> _uploadAndAnalyzePdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final bytes = result.files.first.bytes;
    if (bytes == null) return;

    setState(() => _analyzing = true);
    try {
      final document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final text = extractor.extractText();
      document.dispose();

      if (text.trim().isEmpty) {
        if (!mounted) return;
        setState(() => _analyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF\'den metin okunamadı.')),
        );
        return;
      }

      final suggestions = await GeminiService.analyzePdfSchedule(
        text.length > 8000 ? text.substring(0, 8000) : text,
      );
      if (!mounted) return;
      setState(() => _analyzing = false);

      if (suggestions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF\'de sınav programı bulunamadı. '
                'Farklı bir PDF dene.'),
          ),
        );
        return;
      }
      _showConfirmSheet(suggestions, 'PDF', result.files.first.name);
    } catch (_) {
      if (mounted) {
        setState(() => _analyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF analiz edilirken hata oluştu.')),
        );
      }
    }
  }

  Future<void> _searchSchedule() async {
    final uni = (_userData?['university'] as String?) ?? '';
    final dept = (_userData?['department'] as String?) ?? '';

    if (uni.isEmpty || dept.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Önce profil bilgilerini güncelle.')));
      return;
    }

    setState(() => _searching = true);
    try {
      final suggestions = await GeminiService.searchExamSchedule(
        university: uni,
        department: dept,
      );
      if (!mounted) return;
      setState(() => _searching = false);

      if (suggestions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '$uni sınav programı bulunamadı. '
              'Tekrar deneyin veya PDF ekleyerek sınav takviminizi oluşturun.'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'PDF Yükle',
            onPressed: _uploadAndAnalyzePdf,
          ),
        ));
        return;
      }
      _showConfirmSheet(suggestions, uni, dept);
    } catch (_) {
      if (mounted) {
        setState(() => _searching = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Arama sırasında hata oluştu.')));
      }
    }
  }

  void _showConfirmSheet(
      List<Map<String, dynamic>> suggestions, String uni, String dept) {
    final selected = List<bool>.filled(suggestions.length, true);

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
                // Handle + başlık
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
                          const Text('Bulunan Sınavlar',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary)),
                          const Spacer(),
                          Text('${suggestions.length} sonuç',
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
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 14, color: AppColors.amber),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'Üniversitenin resmi sitesinden doğrula. '
                                'AI yanılabilir.',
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

                // Liste
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    itemCount: suggestions.length,
                    separatorBuilder: (context, index) => const Divider(
                        height: 16, color: AppColors.border, thickness: 0.5),
                    itemBuilder: (_, i) {
                      final s = suggestions[i];
                      final isVize =
                          (s['type'] as String? ?? '') == 'Vize';
                      DateTime? date;
                      try {
                        date = DateTime.parse(s['date'] as String? ?? '');
                      } catch (_) {}

                      return GestureDetector(
                        onTap: () =>
                            setSheet(() => selected[i] = !selected[i]),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          s['courseName'] as String? ?? '—',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary),
                                        ),
                                      ),
                                      _typeChip(
                                          s['type'] as String? ?? '—'),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_outlined,
                                          size: 11,
                                          color: isVize
                                              ? AppColors.red
                                              : AppColors.amber),
                                      const SizedBox(width: 4),
                                      Text(
                                        date != null
                                            ? '${date.day} ${_monthLong(date.month)} ${date.year}'
                                            : (s['date'] as String? ?? '—'),
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary),
                                      ),
                                      if ((s['time'] as String? ?? '')
                                          .isNotEmpty) ...[
                                        const Text(' · ',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color:
                                                    AppColors.textTertiary)),
                                        Text(s['time'] as String,
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color:
                                                    AppColors.textSecondary)),
                                      ],
                                      if ((s['room'] as String? ?? '')
                                          .isNotEmpty) ...[
                                        const Text(' · ',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color:
                                                    AppColors.textTertiary)),
                                        Text(s['room'] as String,
                                            style: const TextStyle(
                                                fontSize: 11,
                                                color:
                                                    AppColors.textSecondary)),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Ekle butonu
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: ElevatedButton(
                    onPressed: count == 0
                        ? null
                        : () {
                            final toAdd = <ExamModel>[];
                            for (var i = 0; i < suggestions.length; i++) {
                              if (!selected[i]) continue;
                              final s = suggestions[i];
                              DateTime date;
                              try {
                                date = DateTime.parse(
                                    s['date'] as String? ?? '');
                              } catch (_) {
                                continue;
                              }
                              toAdd.add(ExamModel(
                                id: '${DateTime.now().millisecondsSinceEpoch}_$i',
                                courseName:
                                    s['courseName'] as String? ?? 'Bilinmiyor',
                                type: s['type'] as String? ?? 'Vize',
                                date: date,
                                time: s['time'] as String? ?? '—',
                                room: s['room'] as String? ?? '—',
                              ));
                            }
                            Navigator.pop(sheetCtx);
                            setState(() => _exams.addAll(toAdd));
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(
                                    '${toAdd.length} sınav takvime eklendi.')));
                          },
                    child: Text(count == 0
                        ? 'Seçim yap'
                        : '$count sınav ekle'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header()),
          SliverToBoxAdapter(child: _calendar()),
          SliverToBoxAdapter(child: _legend()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('TÜM SINAVLAR',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5)),
                  if (_exams.isNotEmpty)
                    Text('${_exams.length} sınav',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textTertiary)),
                ],
              ),
            ),
          ),
          if (_exams.isEmpty)
            SliverToBoxAdapter(child: _emptyExams())
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) =>
                    _examItem(context, _exams[i], i < _exams.length - 1),
                childCount: _exams.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sınav Takvimi',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(
                  _userData == null
                      ? 'Sınav takvimini takip et'
                      : '${_userData!['department'] ?? ''} · ${_userData!['university'] ?? ''}',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: (_analyzing || _searching) ? null : _uploadAndAnalyzePdf,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.amber,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _analyzing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.picture_as_pdf_rounded,
                            size: 14, color: Colors.white),
                        SizedBox(width: 5),
                        Text('PDF Yükle',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: (_searching || _analyzing) ? null : _searchSchedule,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: _searching
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 13, color: Colors.white),
                        SizedBox(width: 5),
                        Text('AI Ara',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyExams() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          children: [
            const Icon(Icons.event_outlined,
                size: 36, color: AppColors.textTertiary),
            const SizedBox(height: 10),
            const Text('Henüz sınav eklenmedi',
                style: TextStyle(
                    fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: (_searching || _analyzing) ? null : _searchSchedule,
              child: const Text('AI ile sınav programı ara',
                  style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500)),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: (_searching || _analyzing) ? null : _uploadAndAnalyzePdf,
              child: const Text('veya PDF yükle',
                  style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendar() {
    return Container(
      color: Colors.white,
      child: TableCalendar<ExamModel>(
        firstDay: DateTime(2025, 1, 1),
        lastDay: DateTime(2027, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
        eventLoader: _eventsForDay,
        onDaySelected: (selected, focused) => setState(() {
          _selectedDay = selected;
          _focusedDay = focused;
        }),
        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: 'Ay'},
        headerStyle: const HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
          titleTextStyle: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary),
          leftChevronIcon:
              Icon(Icons.chevron_left, color: AppColors.textSecondary),
          rightChevronIcon:
              Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ),
        daysOfWeekStyle: const DaysOfWeekStyle(
          weekdayStyle:
              TextStyle(fontSize: 11, color: AppColors.textTertiary),
          weekendStyle:
              TextStyle(fontSize: 11, color: AppColors.textTertiary),
        ),
        calendarStyle: CalendarStyle(
          todayDecoration: const BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
          selectedDecoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
              color: AppColors.primary, fontWeight: FontWeight.w500),
          todayTextStyle: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w500),
          defaultTextStyle: const TextStyle(
              fontSize: 12, color: AppColors.textPrimary),
          outsideTextStyle: const TextStyle(
              fontSize: 12, color: AppColors.textTertiary),
          markerDecoration: const BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
          markersMaxCount: 1,
        ),
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, day, events) {
            if (events.isEmpty) return const SizedBox.shrink();
            final isVize = events.any((e) => e.type == 'Vize');
            return Positioned(
              bottom: 1,
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isVize ? AppColors.red : AppColors.amber,
                  shape: BoxShape.circle,
                ),
              ),
            );
          },
        ),
        locale: 'tr_TR',
      ),
    );
  }

  Widget _legend() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          _legendItem(AppColors.red, 'Vize'),
          const SizedBox(width: 16),
          _legendItem(AppColors.amber, 'Final'),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: color)),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _examItem(
      BuildContext context, ExamModel exam, bool showDivider) {
    final isVize = exam.type == 'Vize';
    return Dismissible(
      key: Key(exam.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.redLight,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.red, size: 22),
      ),
      onDismissed: (_) =>
          setState(() => _exams.removeWhere((e) => e.id == exam.id)),
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ExamDetailScreen(exam: exam))),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Column(
                        children: [
                          Text('${exam.date.day}',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w500,
                                  color: isVize
                                      ? AppColors.primary
                                      : AppColors.amber)),
                          Text(_monthShort(exam.date.month),
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(exam.courseName,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textPrimary)),
                              ),
                              _typeChip(exam.type),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                              '${exam.time} · ${exam.room} · ${exam.teacher}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                          if (exam.prepPercent > 0) ...[
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: exam.prepPercent / 100,
                                backgroundColor: AppColors.background,
                                color: AppColors.primary,
                                minHeight: 4,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text('Hazırlık %${exam.prepPercent}',
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textTertiary)),
                          ],
                        ],
                      ),
                    ),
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

  Widget _typeChip(String type) {
    final isVize = type == 'Vize';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isVize ? AppColors.redLight : AppColors.amberLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(type,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isVize ? AppColors.red : AppColors.amber)),
    );
  }

  String _monthShort(int m) {
    const months = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'
    ];
    return months[m - 1];
  }

  String _monthLong(int m) {
    const months = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];
    return months[m - 1];
  }
}

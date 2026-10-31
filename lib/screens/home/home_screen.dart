import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../models/exam_model.dart';
import '../../models/note_model.dart';
import '../../services/auth_service.dart';
import '../exams/exam_detail_screen.dart';
import '../notes/note_detail_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onNavigateToCommunity;
  const HomeScreen({super.key, this.onNavigateToCommunity});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final data = await AuthService.getUserData();
    if (mounted) setState(() => _userData = data);
  }

  String get _firstName {
    final full = AuthService.currentUser?.displayName ?? _userData?['displayName'] ?? '';
    return full.isNotEmpty ? full.split(' ').first : 'Merhaba';
  }

  String get _subtitle {
    final dept = _userData?['department'] ?? '';
    final grade = _userData?['grade'] ?? '';
    if (dept.isEmpty && grade.isEmpty) return '';
    if (dept.isEmpty) return grade;
    if (grade.isEmpty) return dept;
    return '$dept · $grade';
  }

  @override
  Widget build(BuildContext context) {
    final exams = MockData.exams;
    final notes = MockData.notes;
    final gno = MockData.gno;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(context, gno)),
          SliverToBoxAdapter(child: _statsGrid(gno, exams, notes)),
          SliverToBoxAdapter(child: _upcomingExams(context, exams)),
          SliverToBoxAdapter(child: _recentNotes(context, notes)),
          SliverToBoxAdapter(child: _communitySnippet(context)),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, double gno) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Merhaba, $_firstName!',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                if (_subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(_subtitle,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                ],
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))
                .then((_) => _loadUser()),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person_outline, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsGrid(double gno, List<ExamModel> exams, List<NoteModel> notes) {
    final upcoming = exams.where((e) => e.date.isAfter(DateTime.now())).length;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 2.2,
        children: [
          _statCard(gno.toStringAsFixed(2), 'GNO'),
          _statCard('$upcoming', 'Yaklaşan sınav'),
          _statCard('${notes.length}', 'Yüklü not'),
          _statCard('%87', 'Devam oranı'),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _upcomingExams(BuildContext context, List<ExamModel> exams) {
    final upcoming = exams
        .where((e) => e.date.isAfter(DateTime.now()))
        .take(2)
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('YAKLAŞAN SINAVLAR',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary, letterSpacing: 0.5)),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: upcoming.asMap().entries.map((entry) {
                final i = entry.key;
                final exam = entry.value;
                return GestureDetector(
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ExamDetailScreen(exam: exam))),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: i < upcoming.length - 1
                          ? const Border(bottom: BorderSide(color: AppColors.border, width: 0.5))
                          : null,
                    ),
                    child: _examRow(exam),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _examRow(ExamModel exam) {
    final isVize = exam.type == 'Vize';
    return Row(
      children: [
        Column(
          children: [
            Text('${exam.date.day}',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: isVize ? AppColors.primary : AppColors.amber)),
            Text(_monthShort(exam.date.month),
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(exam.courseName,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  ),
                  _typeChip(exam.type),
                ],
              ),
              const SizedBox(height: 2),
              Text('${exam.time} · ${exam.room}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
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
                    style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
              ],
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.textTertiary, size: 18),
      ],
    );
  }

  Widget _recentNotes(BuildContext context, List<NoteModel> notes) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('SON NOTLARIM',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary, letterSpacing: 0.5)),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: notes.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.description_outlined,
                              size: 32, color: AppColors.textTertiary),
                          SizedBox(height: 8),
                          Text('Henüz not eklenmedi',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: notes.take(2).toList().asMap().entries.map((entry) {
                      final i = entry.key;
                      final note = entry.value;
                      return GestureDetector(
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => NoteDetailScreen(note: note))),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: i < 1
                                ? const Border(bottom: BorderSide(color: AppColors.border, width: 0.5))
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: note.thumbColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.description_outlined, color: note.iconColor, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(note.title,
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                                    Text('${note.courseName} · ${note.date}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                  ],
                                ),
                              ),
                              _noteStatusChip(note.status),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right, color: AppColors.textTertiary, size: 18),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _communitySnippet(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('TOPLULUKTAN',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary, letterSpacing: 0.5)),
          ),
          GestureDetector(
            onTap: () => widget.onNavigateToCommunity?.call(),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: const Row(
                children: [
                  Icon(Icons.group_outlined, color: AppColors.textTertiary, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Topluluğa katıl, not paylaş ve soru sor',
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textTertiary, size: 18),
                ],
              ),
            ),
          ),
        ],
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
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: isVize ? AppColors.red : AppColors.amber)),
    );
  }

  Widget _noteStatusChip(String status) {
    if (status == 'ai_ready') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppColors.greenLight, borderRadius: BorderRadius.circular(20)),
        child: const Text('Hazır', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.green)),
      );
    } else if (status == 'processing') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppColors.amberLight, borderRadius: BorderRadius.circular(20)),
        child: const Text('İşleniyor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.amber)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
      child: Text('0 sayfa',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primaryDark)),
    );
  }

  String _monthShort(int month) {
    const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    return months[month - 1];
  }
}

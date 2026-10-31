import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../core/app_colors.dart';
import '../../data/notes_store.dart';
import '../../models/note_model.dart';
import '../../services/gemini_service.dart';
import 'note_detail_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  late List<NoteModel> _notes;

  static const _thumbColors = [
    AppColors.primaryLight,
    AppColors.greenLight,
    AppColors.amberLight,
    AppColors.blueLight,
    AppColors.redLight,
  ];

  static const _iconColors = [
    AppColors.primaryDark,
    AppColors.green,
    AppColors.amber,
    AppColors.blue,
    AppColors.red,
  ];

  @override
  void initState() {
    super.initState();
    _notes = List.from(NotesStore.notes);
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            const Text('Fotoğraf Ekle',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            _photoOption(
              icon: Icons.camera_alt_outlined,
              label: 'Kamera ile çek',
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickImage(ImageSource.camera);
              },
            ),
            const Divider(height: 0, color: AppColors.border, thickness: 0.5),
            _photoOption(
              icon: Icons.photo_library_outlined,
              label: 'Galeriden seç',
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Text(label,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textPrimary)),
            const Spacer(),
            const Icon(Icons.chevron_right,
                size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (image == null || !mounted) return;

    final bytes = await image.readAsBytes();
    if (!mounted) return;

    final fileName = image.name.replaceAll(RegExp(r'\.(jpg|jpeg|png|webp)$', caseSensitive: false), '');
    final mime = image.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
    _showNoteInfoSheet(fileName, null, isPhoto: true, imageBytes: bytes, mimeType: mime);
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final fileName = file.name.replaceAll('.pdf', '');

    // PDF metnini hemen çıkar (yerel işlem, hızlı)
    String? pdfText;
    final bytes = file.bytes;
    if (bytes != null) {
      try {
        final doc = PdfDocument(inputBytes: bytes);
        pdfText = PdfTextExtractor(doc).extractText();
        doc.dispose();
      } on Exception {
        pdfText = null;
      }
    }

    if (!mounted) return;
    _showNoteInfoSheet(fileName, file.size, content: pdfText);
  }

  // Fotoğraf notu kaydedildikten sonra arka planda AI ile metne çevirir
  Future<void> _extractPhotoText(String noteId, Uint8List bytes, String mime) async {
    try {
      final text = await GeminiService.extractNoteText(bytes, mime);
      NotesStore.update(noteId,
          status: text.isEmpty ? 'pending' : 'ai_ready', content: text);
    } on Exception {
      NotesStore.update(noteId, status: 'pending');
    }
    if (mounted) setState(() => _notes = List.from(NotesStore.notes));
  }

  void _showNoteInfoSheet(String fileName, int? fileSize,
      {bool isPhoto = false, Uint8List? imageBytes, String? mimeType, String? content}) {
    final titleCtrl = TextEditingController(text: fileName);
    final courseCtrl = TextEditingController();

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
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: isPhoto ? AppColors.blueLight : AppColors.redLight,
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(
                      isPhoto ? Icons.image_outlined : Icons.picture_as_pdf_outlined,
                      color: isPhoto ? AppColors.blue : AppColors.red,
                      size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isPhoto ? 'Fotoğraf Eklendi' : 'PDF Yüklendi',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary)),
                      if (fileSize != null)
                        Text(_formatSize(fileSize),
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Not adı',
                style:
                    TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            TextField(
              controller: titleCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Örn: Vize Özeti',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.border, width: 0.5)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.border, width: 0.5)),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Ders adı',
                style:
                    TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            TextField(
              controller: courseCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Örn: Calculus I',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.border, width: 0.5)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:
                        const BorderSide(color: AppColors.border, width: 0.5)),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                final course = courseCtrl.text.trim();
                if (title.isEmpty) return;

                final colorIdx = _notes.length % _thumbColors.length;
                final now = DateTime.now();
                final hasContent = content != null && content.trim().isNotEmpty;
                final newNote = NoteModel(
                  id: 'note_${now.millisecondsSinceEpoch}',
                  title: title,
                  courseName: course.isEmpty ? '—' : course,
                  date:
                      '${now.day} ${_monthShort(now.month)} ${now.year}',
                  status: imageBytes != null
                      ? 'processing'
                      : (hasContent ? 'ai_ready' : 'pending'),
                  pageCount: 0,
                  thumbColor: _thumbColors[colorIdx],
                  iconColor: _iconColors[colorIdx],
                  content: hasContent ? content : null,
                );

                Navigator.pop(sheetCtx);
                NotesStore.add(newNote);
                setState(() => _notes = List.from(NotesStore.notes));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Not eklendi.')));

                // Fotoğraf ise AI arka planda metne çevirsin
                if (imageBytes != null) {
                  _extractPhotoText(newNote.id, imageBytes, mimeType ?? 'image/jpeg');
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _monthShort(int m) {
    const months = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'
    ];
    return months[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header()),
          SliverToBoxAdapter(child: _uploadButtons(context)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('NOTLARIM',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.5)),
                  if (_notes.isNotEmpty)
                    Text('${_notes.length} not',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textTertiary)),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  if (i == _notes.length) return _addCard();
                  return _noteCard(context, _notes[i]);
                },
                childCount: _notes.length + 1,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Not Tarayıcı',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text('Fotoğraf çek veya PDF yükle',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _uploadButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showPhotoOptions,
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label:
                  const Text('Fotoğraf çek', style: TextStyle(fontSize: 13)),
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 46)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickPdf,
              icon: const Icon(Icons.upload_outlined,
                  size: 18, color: AppColors.textPrimary),
              label: const Text('PDF yükle',
                  style: TextStyle(
                      fontSize: 13, color: AppColors.textPrimary)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.border, width: 0.5),
                backgroundColor: Colors.white,
                minimumSize: const Size(0, 46),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _noteCard(BuildContext context, NoteModel note) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => NoteDetailScreen(note: note))),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: note.thumbColor,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Icon(Icons.description_outlined,
                    color: note.iconColor, size: 36),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(note.title,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(note.courseName,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  _statusChip(note.status, note.pageCount),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status, int pageCount) {
    if (status == 'ai_ready') {
      return _chip('AI özeti var', AppColors.greenLight, AppColors.green);
    } else if (status == 'processing') {
      return _chip('İşleniyor', AppColors.amberLight, AppColors.amber);
    } else if (status == 'pending') {
      return _chip('Yüklendi', AppColors.primaryLight, AppColors.primaryDark);
    }
    return _chip('$pageCount sayfa', AppColors.primaryLight, AppColors.primaryDark);
  }

  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w500, color: fg)),
    );
  }

  Widget _addCard() {
    return GestureDetector(
      onTap: _pickPdf,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.border,
              width: 1,
              style: BorderStyle.none),
        ),
        child: DottedBorder(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.add_rounded, color: AppColors.textTertiary, size: 28),
                SizedBox(height: 6),
                Text('Not ekle',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textTertiary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DottedBorder extends StatelessWidget {
  final Widget child;
  const DottedBorder({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DottedBorderPainter(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: child,
      ),
    );
  }
}

class _DottedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    const radius = Radius.circular(12);
    final rect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    final path = Path()..addRRect(rect);
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end.toDouble()), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

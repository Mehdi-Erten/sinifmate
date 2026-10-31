import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/app_colors.dart';
import '../../data/mock_data.dart';
import '../../services/firestore_service.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedBolum = 'Yazılım Mühendisliği';
  String _selectedDers = 'Tümü';

  List<String> get _bolumler => MockData.bolumler;

  final List<String> _dersler = ['Tümü', 'Veri Yapıları', 'Matematik II', 'Algoritmalar', 'Devre Teorisi'];

  final List<Map<String, String>> _messages = [];

  final List<Map<String, dynamic>> _communityNotes = [];

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _msgController = TextEditingController();
  int? _memberCount;
  final Set<String> _blockedUsers = {};
  bool _rulesAccepted = false;
  bool _noteFileSelected = false;

  Future<void> _loadModeration() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _blockedUsers.addAll(prefs.getStringList('blocked_users') ?? []);
      _rulesAccepted = prefs.getBool('community_rules_accepted') ?? false;
    });
  }

  void _showRulesSheet({VoidCallback? onAccepted}) {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.gavel_rounded, size: 18, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Topluluk Kuralları',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              '• Saygılı ol — hakaret, taciz ve nefret söylemi yasaktır.\n'
              '• Telif hakkı ihlali içeren içerik paylaşma.\n'
              '• Spam ve reklam yasaktır.\n'
              '• Başkalarının kişisel bilgilerini paylaşma.\n\n'
              'Uygunsuz bir içeriği üzerine uzun basarak şikayet edebilir '
              'veya kullanıcıyı engelleyebilirsin. Kurallara uymayan içerikler '
              '24 saat içinde kaldırılır, tekrarlayan ihlallerde hesap kapatılır.',
              style: TextStyle(
                  fontSize: 13, color: AppColors.textSecondary, height: 1.6),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('community_rules_accepted', true);
                  if (!mounted) return;
                  setState(() => _rulesAccepted = true);
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  onAccepted?.call();
                },
                child: const Text('Kuralları Kabul Ediyorum'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showModerationSheet(String name, String content, String type) {
    if (name.isEmpty || name == 'Sen') return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: AppColors.red),
              title: const Text('Şikayet Et', style: TextStyle(fontSize: 14)),
              subtitle: const Text('Bu içeriği uygunsuz olarak bildir',
                  style: TextStyle(fontSize: 12)),
              onTap: () async {
                Navigator.pop(sheetCtx);
                try {
                  await FirestoreService.reportContent(
                    contentType: type,
                    reportedName: name,
                    content: content,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text(
                          'Şikayetin alındı. İçerik 24 saat içinde incelenecek.')));
                } on Exception {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content:
                          Text('Şikayet gönderilemedi, tekrar dene.')));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.block_outlined, color: AppColors.red),
              title: Text('$name kullanıcısını engelle',
                  style: const TextStyle(fontSize: 14)),
              subtitle: const Text(
                  'Bu kullanıcının içeriklerini bir daha görmezsin',
                  style: TextStyle(fontSize: 12)),
              onTap: () async {
                Navigator.pop(sheetCtx);
                setState(() => _blockedUsers.add(name));
                final prefs = await SharedPreferences.getInstance();
                await prefs.setStringList(
                    'blocked_users', _blockedUsers.toList());
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$name engellendi.')));
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
  String? _selectedNoteFileName;
  String? _attachedFileName;

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.isNotEmpty && mounted) {
      setState(() => _attachedFileName = result.files.first.name);
    }
  }

  Future<void> _pickNoteFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.isNotEmpty && mounted) {
      setState(() {
        _noteFileSelected = true;
        _selectedNoteFileName = result.files.first.name;
      });
    }
  }

  Future<void> _loadMemberCount() async {
    try {
      final count = await FirestoreService.getUserCount();
      if (mounted) setState(() => _memberCount = count);
    } on Exception {
      // Sayı yüklenemezse başlıkta sayı gösterilmez
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadModeration();
    _loadMemberCount();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    _msgController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _header(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _sohbetTab(),
                _notlarTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      color: AppColors.primary,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 52, left: 16, right: 16, bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Topluluk',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                      Text(
                        _memberCount == null ? 'SınıfMate topluluğu' : '$_memberCount üye',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _showBolumSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.grid_view_rounded, color: Colors.white, size: 14),
                        const SizedBox(width: 6),
                        Text(
                          _selectedBolum.length > 14 ? '${_selectedBolum.substring(0, 14)}...' : _selectedBolum,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabController,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.white,
            indicatorWeight: 2,
            tabs: const [
              Tab(text: 'Sohbet'),
              Tab(text: 'Notlar'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sohbetTab() {
    final visible =
        _messages.where((m) => !_blockedUsers.contains(m['name'])).toList();
    final filtered = _selectedDers == 'Tümü'
        ? visible
        : visible.where((m) => m['ders'] == _selectedDers).toList();

    return Column(
      children: [
        _dersFilter(),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: filtered.length,
            itemBuilder: (context, i) => GestureDetector(
              onLongPress: () => _showModerationSheet(
                  filtered[i]['name'] ?? '', filtered[i]['msg'] ?? '', 'message'),
              child: _chatMessage(filtered[i]),
            ),
          ),
        ),
        _chatInput(),
      ],
    );
  }

  Widget _notlarTab() {
    final visible = _communityNotes
        .where((n) => !_blockedUsers.contains(n['name']))
        .toList();
    final filtered = _selectedDers == 'Tümü'
        ? visible
        : visible.where((n) => n['ders'] == _selectedDers).toList();

    return Column(
      children: [
        _dersFilter(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: filtered.length,
            itemBuilder: (context, i) => GestureDetector(
              onLongPress: () => _showModerationSheet(
                  filtered[i]['name'] as String? ?? '',
                  filtered[i]['file'] as String? ?? '',
                  'note'),
              child: _notePost(filtered[i]),
            ),
          ),
        ),
        _notlarInput(),
      ],
    );
  }

  Widget _dersFilter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: _dersler.map((d) {
            final active = _selectedDers == d;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onTap: () => setState(() => _selectedDers = d),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(d,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: active ? Colors.white : AppColors.textSecondary)),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _chatMessage(Map<String, String> msg) {
    final colors = [AppColors.primaryLight, AppColors.greenLight, AppColors.blueLight, AppColors.amberLight];
    final fgColors = [AppColors.primaryDark, AppColors.green, AppColors.blue, AppColors.amber];
    final colorIdx = msg['init']!.codeUnitAt(0) % 4;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: colors[colorIdx], shape: BoxShape.circle),
            child: Center(
              child: Text(msg['init']!,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: fgColors[colorIdx])),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(msg['name']!,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.blueLight, borderRadius: BorderRadius.circular(20)),
                      child: Text(msg['ders']!,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.blue)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                  ),
                  child: Text(msg['msg']!, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.5)),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(msg['time']!, style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                    const Text(' · ', style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                    Text(msg['uni']!, style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {},
                      child: const Text('Yanıtla', style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w500)),
                    ),
                    if (msg['name'] != 'Sen') ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _showModerationSheet(
                            msg['name'] ?? '', msg['msg'] ?? '', 'message'),
                        child: const Text('Şikayet Et',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.textTertiary)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chatInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_attachedFileName != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file, color: AppColors.primary, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(_attachedFileName!,
                        style: const TextStyle(fontSize: 12, color: AppColors.primaryDark),
                        overflow: TextOverflow.ellipsis),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _attachedFileName = null),
                    child: const Icon(Icons.close, color: AppColors.primary, size: 14),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.attach_file_outlined,
                    color: _attachedFileName != null
                        ? AppColors.primary
                        : AppColors.textSecondary),
                onPressed: _pickAttachment,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              Expanded(
                child: TextField(
                  controller: _msgController,
                  decoration: const InputDecoration(
                    hintText: 'Mesaj yaz...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    filled: true,
                    fillColor: AppColors.background,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  final text = _msgController.text.trim();
                  if (text.isEmpty && _attachedFileName == null) return;
                  if (!_rulesAccepted) {
                    _showRulesSheet();
                    return;
                  }
                  setState(() {
                    _messages.add({
                      'name': 'Sen',
                      'init': 'SN',
                      'uni': 'İTÜ',
                      'ders': _selectedDers == 'Tümü' ? 'Genel' : _selectedDers,
                      'msg': _attachedFileName != null
                          ? (text.isNotEmpty ? '$text\n📎 $_attachedFileName' : '📎 $_attachedFileName')
                          : text,
                      'time': 'Şimdi',
                    });
                    _msgController.clear();
                    _attachedFileName = null;
                  });
                  _scrollToBottom();
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _notePost(Map<String, dynamic> note) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                    child: Center(
                      child: Text(note['init'],
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primaryDark)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note['name'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                      Text('${note['uni']} · ${note['time']}', style: const TextStyle(fontSize: 10, color: AppColors.textTertiary)),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
                child: Text(note['ders'], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.primaryDark)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(note['file'], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                      Text('${note['pages']} sayfa · AI özeti var',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('İndir', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primaryDark)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              GestureDetector(
                onTap: () {},
                child: Row(
                  children: [
                    const Icon(Icons.favorite_border_rounded, size: 15, color: AppColors.textTertiary),
                    const SizedBox(width: 3),
                    Text('${note['likes']}', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                onTap: () {},
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: AppColors.textTertiary),
                    const SizedBox(width: 3),
                    Text('${note['comments']} yorum', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _notlarInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: Column(
        children: [
          if (_noteFileSelected && _selectedNoteFileName != null)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.greenLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.green, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_selectedNoteFileName!,
                        style: const TextStyle(fontSize: 12, color: AppColors.green),
                        overflow: TextOverflow.ellipsis),
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _noteFileSelected = false;
                      _selectedNoteFileName = null;
                    }),
                    child: const Icon(Icons.close, color: AppColors.green, size: 16),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              GestureDetector(
                onTap: _pickNoteFile,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _noteFileSelected ? AppColors.greenLight : AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Icon(Icons.upload_outlined,
                      color: _noteFileSelected ? AppColors.green : AppColors.textSecondary, size: 20),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: _noteFileSelected ? 'Açıklama ekle (isteğe bağlı)...' : 'Not paylaşmak için önce dosya yükle',
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                    enabledBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      borderSide: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    filled: true,
                    fillColor: AppColors.background,
                  ),
                  enabled: _noteFileSelected,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _noteFileSelected
                    ? () {
                        if (!_rulesAccepted) {
                          _showRulesSheet();
                          return;
                        }
                        setState(() {
                          _noteFileSelected = false;
                          _selectedNoteFileName = null;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Not paylaşıldı!'), duration: Duration(seconds: 2)),
                        );
                      }
                    : null,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _noteFileSelected ? AppColors.primary : AppColors.border,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBolumSheet() {
    final searchCtrl = TextEditingController();
    List<String> filtered = List.from(_bolumler);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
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
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Bölüm değiştir',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: searchCtrl,
                      autofocus: true,
                      onChanged: (q) {
                        final query = q.trim().toLowerCase();
                        setSheet(() {
                          filtered = query.isEmpty
                              ? List.from(_bolumler)
                              : _bolumler
                                  .where((b) => b.toLowerCase().contains(query))
                                  .toList();
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Bölüm ara...',
                        prefixIcon: const Icon(Icons.search,
                            size: 18, color: AppColors.textTertiary),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: AppColors.border, width: 0.5)),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                                color: AppColors.border, width: 0.5)),
                        filled: true,
                        fillColor: AppColors.background,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Divider(height: 0, color: AppColors.border),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text('Bölüm bulunamadı',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary)),
                      )
                    : ListView.separated(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) => const Divider(
                            height: 0,
                            color: AppColors.border,
                            thickness: 0.5,
                            indent: 16),
                        itemBuilder: (_, i) {
                          final b = filtered[i];
                          final isSelected = b == _selectedBolum;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            title: Text(b,
                                style: TextStyle(
                                    fontSize: 13,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                    fontWeight: isSelected
                                        ? FontWeight.w500
                                        : FontWeight.normal)),
                            trailing: isSelected
                                ? const Icon(Icons.check_rounded,
                                    color: AppColors.primary, size: 18)
                                : null,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            tileColor: isSelected
                                ? AppColors.primaryLight
                                : null,
                            onTap: () {
                              setState(() => _selectedBolum = b);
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
}

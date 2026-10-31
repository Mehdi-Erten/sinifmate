import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class FirestoreService {
  static final _db = FirebaseFirestore.instance;

  static String? get _uid => AuthService.currentUser?.uid;

  // ── Kullanıcı ──
  static Future<Map<String, dynamic>?> getUser() async {
    if (_uid == null) return null;
    final doc = await _db.collection('users').doc(_uid).get();
    return doc.data();
  }

  static Future<void> updateUser(Map<String, dynamic> data) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).update(data);
  }

  static Future<int> getUserCount() async {
    final snap = await _db.collection('users').count().get();
    return snap.count ?? 0;
  }

  // ── Moderasyon ──
  static Future<void> reportContent({
    required String contentType, // 'message' veya 'note'
    required String reportedName,
    required String content,
  }) async {
    await _db.collection('reports').add({
      'reporterUid': _uid ?? 'anonymous',
      'contentType': contentType,
      'reportedName': reportedName,
      'content': content,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ── AI mesaj limiti ──
  static String get _today =>
      DateTime.now().toIso8601String().substring(0, 10); // "2026-06-28"

  static Future<int> getRemainingAiMessages() async {
    if (_uid == null) return 0;
    final doc = await _db.collection('users').doc(_uid).get();
    final data = doc.data();
    if (data == null) return 5;
    if (data['isPro'] == true) return 9999;
    final date = data['aiMessageDate'] as String?;
    final used = (data['aiMessagesUsed'] as int?) ?? 0;
    final bonus = (data['aiMessageBonus'] as int?) ?? 0;
    if (date != _today) return 5 + bonus; // yeni gün, sıfırla
    return (5 + bonus - used).clamp(0, 9999);
  }

  // Mesaj gönderildiğinde çağrılır, false dönerse limit dolmuş
  static Future<bool> consumeAiMessage() async {
    if (_uid == null) return false;
    final doc = await _db.collection('users').doc(_uid).get();
    final data = doc.data() ?? {};
    if (data['isPro'] == true) return true;

    final date = data['aiMessageDate'] as String?;
    int used = (data['aiMessagesUsed'] as int?) ?? 0;
    int bonus = (data['aiMessageBonus'] as int?) ?? 0;

    if (date != _today) { used = 0; bonus = 0; } // yeni gün sıfırla

    if (used >= 5 + bonus) return false; // limit doldu

    await _db.collection('users').doc(_uid).update({
      'aiMessagesUsed': used + 1,
      'aiMessageDate': _today,
      'aiMessageBonus': bonus,
    });
    return true;
  }

  // Reklam izlendi — +5 mesaj bonus
  static Future<void> addAdBonus() async {
    if (_uid == null) return;
    final doc = await _db.collection('users').doc(_uid).get();
    final data = doc.data() ?? {};
    final date = data['aiMessageDate'] as String?;
    int used = (data['aiMessagesUsed'] as int?) ?? 0;
    int bonus = (data['aiMessageBonus'] as int?) ?? 0;
    if (date != _today) { used = 0; bonus = 0; }
    await _db.collection('users').doc(_uid).update({
      'aiMessagesUsed': used,
      'aiMessageDate': _today,
      'aiMessageBonus': bonus + 5,
    });
  }

  // Pro yap
  static Future<void> setPro(bool value) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).update({'isPro': value});
  }

  // ── Sınavlar ──
  static Stream<List<Map<String, dynamic>>> examsStream() {
    if (_uid == null) return const Stream.empty();
    return _db
        .collection('users')
        .doc(_uid)
        .collection('exams')
        .orderBy('date')
        .snapshots()
        .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  static Future<void> addExam(Map<String, dynamic> data) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).collection('exams').add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateExam(String examId, Map<String, dynamic> data) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).collection('exams').doc(examId).update(data);
  }

  static Future<void> deleteExam(String examId) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).collection('exams').doc(examId).delete();
  }

  // ── Notlar ──
  static Stream<List<Map<String, dynamic>>> notesStream() {
    if (_uid == null) return const Stream.empty();
    return _db
        .collection('users')
        .doc(_uid)
        .collection('notes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  static Future<String> addNote(Map<String, dynamic> data) async {
    final ref = await _db.collection('users').doc(_uid).collection('notes').add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  static Future<void> deleteNote(String noteId) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).collection('notes').doc(noteId).delete();
  }

  // ── Dersler ──
  static Stream<List<Map<String, dynamic>>> derslerStream() {
    if (_uid == null) return const Stream.empty();
    return _db
        .collection('users')
        .doc(_uid)
        .collection('dersler')
        .snapshots()
        .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  static Future<void> addDers(Map<String, dynamic> data) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).collection('dersler').add(data);
  }

  static Future<void> updateDers(String dersId, Map<String, dynamic> data) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).collection('dersler').doc(dersId).update(data);
  }

  // ── Topluluk mesajları ──
  static Stream<List<Map<String, dynamic>>> communityMessagesStream(String department) {
    return _db
        .collection('community')
        .doc(department)
        .collection('messages')
        .orderBy('createdAt')
        .limitToLast(100)
        .snapshots()
        .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  static Future<void> sendMessage({
    required String department,
    required String message,
    required String courseName,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) return;
    await _db.collection('community').doc(department).collection('messages').add({
      'message': message,
      'courseName': courseName,
      'authorName': user.displayName ?? 'Anonim',
      'authorId': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ── Topluluk notları ──
  static Stream<List<Map<String, dynamic>>> communityNotesStream(String department) {
    return _db
        .collection('community')
        .doc(department)
        .collection('notes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  static Future<void> shareNote({
    required String department,
    required String courseName,
    required String fileName,
    required int pageCount,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) return;
    final userData = await getUser();
    await _db.collection('community').doc(department).collection('notes').add({
      'fileName': fileName,
      'courseName': courseName,
      'pageCount': pageCount,
      'authorName': user.displayName ?? 'Anonim',
      'authorId': user.uid,
      'university': userData?['university'] ?? '',
      'likes': 0,
      'comments': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

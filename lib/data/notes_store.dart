import '../models/note_model.dart';

/// Yüklenen notları ekranlar arasında paylaşan bellek içi depo.
class NotesStore {
  NotesStore._();

  static final List<NoteModel> _notes = [];

  static List<NoteModel> get notes => List.unmodifiable(_notes);

  static void add(NoteModel note) => _notes.insert(0, note);

  static void remove(String id) => _notes.removeWhere((n) => n.id == id);

  static void update(String id, {String? status, String? content}) {
    final i = _notes.indexWhere((n) => n.id == id);
    if (i == -1) return;
    _notes[i] = _notes[i].copyWith(status: status, content: content);
  }
}

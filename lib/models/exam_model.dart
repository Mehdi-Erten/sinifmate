class ExamModel {
  final String id;
  final String courseName;
  final String type;
  final DateTime date;
  final String time;
  final String room;
  final String teacher;
  final int prepPercent;

  const ExamModel({
    required this.id,
    required this.courseName,
    required this.type,
    required this.date,
    required this.time,
    required this.room,
    this.teacher = '—',
    this.prepPercent = 0,
  });
}

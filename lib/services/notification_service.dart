import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;
import '../models/exam_model.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _prefKey = 'exam_notifications_enabled';
  static const _channelId = 'exam_reminders';

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: androidSettings));

    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          _channelId,
          'Sınav Hatırlatmaları',
          description: 'Sınavlardan 1 gün önce 09:00\'da hatırlatma bildirimi',
          importance: Importance.high,
        ));

    final enabled = await isEnabled();
    if (enabled) await scheduleAllExams([]);
  }

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  static Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
  }

  static Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  static Future<void> scheduleAllExams(List<ExamModel> exams) async {
    await _plugin.cancelAll();
    for (final exam in exams) {
      await _schedule(exam);
    }
  }

  static Future<void> _schedule(ExamModel exam) async {
    final reminderDay = exam.date.subtract(const Duration(days: 1));
    if (reminderDay.isBefore(DateTime.now())) return;

    final scheduled = tz.TZDateTime(
      tz.local,
      reminderDay.year,
      reminderDay.month,
      reminderDay.day,
      9, 0,
    );

    await _plugin.zonedSchedule(
      exam.id.hashCode.abs() % 100000,
      'Yarın Sınavın Var! 📚',
      '${exam.courseName} ${exam.type} — Saat ${exam.time}, ${exam.room}',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Sınav Hatırlatmaları',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

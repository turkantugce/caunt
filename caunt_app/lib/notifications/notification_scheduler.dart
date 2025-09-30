import 'dart:math';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationScheduler {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const channelId = 'water_channel';
  static const channelName = 'Su Hatırlatıcı';
  static const int baseId = 1000;

  static const _platform = MethodChannel('caunt_app/exact_alarm');

  static final List<String> _messages = [
    "Su içtin mi?",
    "Susadın mı? Şimdi içmenin tam zamanı!",
    "Bir bardak su seni bekliyor 💧",
    "Su iç, zinde kal!",
  ];

  /// Başlatma
  static Future<void> init() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(initSettings);

    // Android için bildirim kanalı
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            importance: Importance.max,
            description: 'Su içme hatırlatıcı bildirimleri',
          ),
        );
  }

  static String _randomMessage() {
    final r = Random().nextInt(_messages.length);
    return _messages[r];
  }

  /// Tüm bildirimleri iptal et
  static Future<void> cancelWaterReminders() async {
    for (int i = baseId; i < baseId + 1000; i++) {
      try {
        await _plugin.cancel(i);
      } catch (_) {}
    }
    print('Tüm su hatırlatıcıları iptal edildi');
  }

  /// Belirli saat/dakikadan sonraki zamanı hesapla
  static tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Android 12+ cihazlarda exact alarm iznini kontrol eder
  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;

    try {
      final result = await _platform.invokeMethod('canScheduleExactAlarms');
      return result as bool;
    } catch (e) {
      print('Exact alarm izni kontrol edilemedi: $e');
      return false;
    }
  }

  /// Bildirim planlama helper
  static Future<void> _scheduleNotification(
      int id, tz.TZDateTime dt, String message) async {
    try {
      await _plugin.zonedSchedule(
        id,
        channelName,
        message,
        dt,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            importance: Importance.max,
            channelDescription: 'Su içme hatırlatıcıları',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidAllowWhileIdle: true,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      print(
          '✅ Bildirim $id zamanlandı: ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}');
    } catch (e) {
      print('❌ Bildirim $id zamanlanamadı: $e');
    }
  }

  /// Otomatik zamanlama
  static Future<void> scheduleAuto(
      {int start = 8, int end = 23, int count = 6}) async {
    await cancelWaterReminders();

    if (count <= 0) return;

    final hasPermission = await canScheduleExactAlarms();
    if (!hasPermission) {
      print(
          '⚠️ Exact alarm izni verilmemiş, bildirimler normal şekilde planlanacak.');
    }

    final totalMinutes = (end - start) * 60;
    final interval = totalMinutes ~/ (count - 1 == 0 ? 1 : (count - 1));

    for (int i = 0; i < count; i++) {
      final minutesFromStart = interval * i;
      final hour = start + (minutesFromStart ~/ 60);
      final minute = minutesFromStart % 60;
      final dt = _nextInstanceOf(hour, minute);
      final id = baseId + i;

      await _scheduleNotification(id, dt, _randomMessage());
    }
  }

  /// Manuel zamanlama
  static Future<void> scheduleManual(
      int startHour, int endHour, int count) async {
    await cancelWaterReminders();

    if (count <= 0) return;

    final hasPermission = await canScheduleExactAlarms();
    if (!hasPermission) {
      print(
          '⚠️ Exact alarm izni verilmemiş, bildirimler normal şekilde planlanacak.');
    }

    final totalMinutes = (endHour - startHour) * 60;
    if (totalMinutes <= 0) return;

    final interval = totalMinutes ~/ count;

    for (int i = 0; i < count; i++) {
      final minutesFromStart = interval * i + (interval ~/ 2);
      final hour = startHour + (minutesFromStart ~/ 60);
      final minute = minutesFromStart % 60;
      final dt = _nextInstanceOf(hour, minute);
      final id = baseId + i;

      await _scheduleNotification(id, dt, _randomMessage());
    }
  }

  /// Belirli bir tarih için
  static Future<void> scheduleSpecific(
      DateTime dateTime, String message) async {
    final hasPermission = await canScheduleExactAlarms();
    if (!hasPermission) {
      print(
          '⚠️ Exact alarm izni verilmemiş, bildirimler normal şekilde planlanacak.');
    }

    final id = baseId + dateTime.hashCode % 1000;
    final tzDateTime = tz.TZDateTime.from(dateTime, tz.local);

    await _scheduleNotification(id, tzDateTime, message);
  }

  /// Bekleyen bildirimleri listele
  static Future<void> listScheduledNotifications() async {
    final pendingNotifications = await _plugin.pendingNotificationRequests();
    print('Bekleyen bildirim sayısı: ${pendingNotifications.length}');
    for (final notification in pendingNotifications) {
      print('ID: ${notification.id}, Mesaj: ${notification.body}');
    }
  }

  /// Zaman dilimi yardımcıları
  static List<String> getAvailableTimeZones() {
    return tz.timeZoneDatabase.locations.keys.toList();
  }

  static void setLocalTimeZone(String timeZoneName) {
    try {
      final location = tz.getLocation(timeZoneName);
      tz.setLocalLocation(location);
      print('Zaman dilimi ayarlandı: $timeZoneName');
    } catch (e) {
      print('Zaman dilimi ayarlanamadı: $e');
    }
  }
}

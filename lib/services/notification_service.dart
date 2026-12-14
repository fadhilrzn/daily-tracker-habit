import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'habit_reminder_channel';
  static const String _channelName = 'Pengingat Habit';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifikasi pengingat habit harian',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    ),
  );

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'Notifikasi pengingat habit harian',
            importance: Importance.max,
            enableVibration: true,
            playSound: true,
          ),
        );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();

    _initialized = true;
  }

  Future<bool> hasExactAlarmPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.canScheduleExactNotifications() ?? false;
  }

  Future<void> openExactAlarmSettings() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestExactAlarmsPermission();
  }

  /// Notifikasi langsung — muncul seketika untuk testing
  Future<void> showTestNotification() async {
    await init();
    await _plugin.show(
      id: 999,
      title: '⏰ Waktunya: Gym',
      body: 'Jangan lupa selesaikan habit-mu hari ini 💪',
      notificationDetails: _details,
    );
  }

  /// Jadwalkan reminder harian berulang pada jam yang dipilih
  Future<bool> scheduleHabitReminder({
    required int habitId,
    required String habitName,
    required int hour,
    required int minute,
  }) async {
    await init();

    final hasPermission = await hasExactAlarmPermission();

    final now = tz.TZDateTime.now(tz.local);
    var target = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (target.isBefore(now)) {
      target = target.add(const Duration(days: 1));
    }

    if (hasPermission) {
      await _plugin.zonedSchedule(
        id: habitId,
        title: '⏰ Waktunya: $habitName',
        body: 'Jangan lupa selesaikan habit-mu hari ini 💪',
        scheduledDate: target,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } else {
      await _plugin.zonedSchedule(
        id: habitId,
        title: '⏰ Waktunya: $habitName',
        body: 'Jangan lupa selesaikan habit-mu hari ini 💪',
        scheduledDate: target,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return false;
    }
  }

  Future<void> cancelHabitReminder(int habitId) async {
    await init();
    await _plugin.cancel(id: habitId);
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    await init();
    return await _plugin.pendingNotificationRequests();
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.hour = 9,
    this.minute = 0,
  });

  final bool enabled;
  final int hour;
  final int minute;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _dailyReminderId = 1001;
  static const int _adminQuoteNotificationId = 2001;
  static const int _adminLessonNotificationId = 2002;
  static const String _prefEnabledKey = 'volver_a_mi_daily_reminder_enabled';
  static const String _prefHourKey = 'volver_a_mi_daily_reminder_hour';
  static const String _prefMinuteKey = 'volver_a_mi_daily_reminder_minute';
  static const String _prefLastNotifiedQuoteIdKey =
      'volver_a_mi_last_notified_quote_id';
  static const String _prefLastNotifiedLessonIdKey =
      'volver_a_mi_last_notified_lesson_id';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _timezonesInitialized = false;

  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (_initialized || !isPlatformSupported) return;

    _ensureTimezones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    try {
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (_) {
      // Keep app stable on environments without native notification channels.
    }
  }

  Future<ReminderSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return ReminderSettings(
        enabled: prefs.getBool(_prefEnabledKey) ?? false,
        hour: prefs.getInt(_prefHourKey) ?? 9,
        minute: prefs.getInt(_prefMinuteKey) ?? 0,
      );
    } catch (_) {
      return const ReminderSettings();
    }
  }

  Future<void> _saveSettings(ReminderSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefEnabledKey, settings.enabled);
      await prefs.setInt(_prefHourKey, settings.hour);
      await prefs.setInt(_prefMinuteKey, settings.minute);
    } catch (_) {
      // Ignore storage errors safely.
    }
  }

  Future<bool> requestPermission() async {
    if (!isPlatformSupported) return true;
    await initialize();

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
    } catch (_) {
      return false;
    }

    return true;
  }

  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    final settings = ReminderSettings(
      enabled: true,
      hour: hour,
      minute: minute,
    );

    if (!isPlatformSupported) {
      await _saveSettings(settings);
      return true;
    }

    await initialize();
    final granted = await requestPermission();
    if (!granted) {
      return false;
    }

    _ensureTimezones();
    final location = _resolveLocalLocation();
    final now = tz.TZDateTime.now(location);
    var scheduled = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'volver_a_mi_daily_reminder',
        'Recordatorio diario',
        channelDescription:
            'Recordatorio amable para leer tu mensaje del día y registrar cómo te sientes.',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _plugin.zonedSchedule(
        id: _dailyReminderId,
        title: 'Volver a Mí · Tu pausa de hoy',
        body:
            'Tómate un minuto para leer tu mensaje del día y registrar cómo te sientes.',
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      await _saveSettings(settings);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelDailyReminder({int? keepHour, int? keepMinute}) async {
    final current = await loadSettings();
    final updated = current.copyWith(
      enabled: false,
      hour: keepHour ?? current.hour,
      minute: keepMinute ?? current.minute,
    );
    await _saveSettings(updated);

    if (!isPlatformSupported) return;
    await initialize();
    try {
      await _plugin.cancel(id: _dailyReminderId);
    } catch (_) {
      // Ignore cancel errors on unsupported runtimes.
    }
  }

  Future<bool> showInstantNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!isPlatformSupported) return false;
    await initialize();

    final granted = await requestPermission();
    if (!granted) return false;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'volver_a_mi_admin_updates',
        'Mensajes y lecciones del creador',
        channelDescription:
            'Avisos cuando el creador publica una nueva frase del día o una nueva lección.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> notifyIfNewAdminContent({
    int? quoteId,
    String? quoteTitle,
    String? quoteBody,
    int? latestLessonId,
    String? lessonTitle,
    String? lessonBody,
  }) async {
    if (!isPlatformSupported) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      if (quoteId != null &&
          quoteId > 0 &&
          quoteBody != null &&
          quoteBody.trim().isNotEmpty) {
        final lastQuoteId = prefs.getInt(_prefLastNotifiedQuoteIdKey);
        if (lastQuoteId != quoteId) {
          await prefs.setInt(_prefLastNotifiedQuoteIdKey, quoteId);
          final title = (quoteTitle != null && quoteTitle.trim().isNotEmpty)
              ? 'Mensaje del día · ${quoteTitle.trim()}'
              : 'Nuevo mensaje del día';
          await showInstantNotification(
            id: _adminQuoteNotificationId,
            title: title,
            body: quoteBody.trim(),
          );
        }
      }

      if (latestLessonId != null &&
          latestLessonId > 0 &&
          lessonBody != null &&
          lessonBody.trim().isNotEmpty) {
        final lastLessonId = prefs.getInt(_prefLastNotifiedLessonIdKey);
        if (lastLessonId != latestLessonId) {
          await prefs.setInt(_prefLastNotifiedLessonIdKey, latestLessonId);
          final title = (lessonTitle != null && lessonTitle.trim().isNotEmpty)
              ? 'Nueva lección · ${lessonTitle.trim()}'
              : 'Nueva lección del creador';
          await showInstantNotification(
            id: _adminLessonNotificationId,
            title: title,
            body: lessonBody.trim(),
          );
        }
      }
    } catch (_) {
      // Keep dashboard smooth even if preferences/notifications fail.
    }
  }

  void _ensureTimezones() {
    if (_timezonesInitialized) return;
    tz_data.initializeTimeZones();
    _timezonesInitialized = true;
  }

  tz.Location _resolveLocalLocation() {
    final localOffset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == localOffset) {
        return location;
      }
    }
    return tz.UTC;
  }
}

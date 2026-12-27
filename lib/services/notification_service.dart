import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum NotificationFailureReason {
  permissionDenied,
  exactAlarmsNotPermitted,
  invalidIcon,
  initializationFailed,
  unknown,
}

class NotificationScheduleResult {
  const NotificationScheduleResult.success({this.usedInexactFallback = false})
    : isSuccess = true,
      failureReason = null,
      errorMessage = null;

  const NotificationScheduleResult.failure({
    required this.failureReason,
    required this.errorMessage,
  }) : isSuccess = false,
       usedInexactFallback = false;

  final bool isSuccess;
  final bool usedInexactFallback;
  final NotificationFailureReason? failureReason;
  final String? errorMessage;
}

typedef DailyScheduleExecutor =
    Future<void> Function(
      AndroidScheduleMode mode, {
      required bool useCustomIcons,
    });

class NotificationTapTarget {
  const NotificationTapTarget({required this.kind, this.itemId});

  final String kind; // 'quote' | 'lesson' | 'media'
  final int? itemId;

  static NotificationTapTarget? parse(String? payload) {
    if (payload == null || payload.trim().isEmpty) return null;
    final parts = payload.trim().split(':');
    if (parts.isEmpty) return null;
    final kind = parts[0];
    if (kind != 'quote' && kind != 'lesson' && kind != 'media') return null;
    final id = parts.length > 1 ? int.tryParse(parts[1]) : null;
    return NotificationTapTarget(kind: kind, itemId: id);
  }
}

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
  static const int _adminMediaNotificationId = 2003;
  static const String _prefEnabledKey = 'volver_a_mi_daily_reminder_enabled';
  static const String _prefHourKey = 'volver_a_mi_daily_reminder_hour';
  static const String _prefMinuteKey = 'volver_a_mi_daily_reminder_minute';
  static const String _prefLastNotifiedQuoteIdKey =
      'volver_a_mi_last_notified_quote_id';
  static const String _prefLastNotifiedLessonIdKey =
      'volver_a_mi_last_notified_lesson_id';
  static const String _prefLastNotifiedMediaIdKey =
      'volver_a_mi_last_notified_media_id';

  static const String _smallIconName = 'ic_stat_mascot';
  static const String _largeIconName = 'ic_notification_mascot';
  static const Color _accentColor = Color(0xFF5B5CE6);

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<NotificationTapTarget> _tapController =
      StreamController<NotificationTapTarget>.broadcast();

  NotificationTapTarget? _pendingTapTarget;
  bool _initialized = false;
  bool _useCustomNotificationIcons = true;
  bool _timezonesInitialized = false;

  Stream<NotificationTapTarget> get onNotificationTap => _tapController.stream;

  NotificationTapTarget? consumePendingTapTarget() {
    final target = _pendingTapTarget;
    _pendingTapTarget = null;
    return target;
  }

  void dispatchTapPayload(String? payload) {
    final target = NotificationTapTarget.parse(payload);
    if (target == null) return;
    if (_tapController.hasListener) {
      _tapController.add(target);
    } else {
      _pendingTapTarget = target;
    }
  }

  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void _logDebug(String message) {
    if (kDebugMode) {
      debugPrint('[NotificationService] $message');
    }
  }

  Future<bool> initialize() async {
    if (_initialized) return true;
    if (!isPlatformSupported) return true;

    _ensureTimezones();

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    final initializedWithMascot = await _tryInitializeWithIcon(
      _smallIconName,
      darwinSettings,
    );

    if (initializedWithMascot) {
      _useCustomNotificationIcons = true;
      _initialized = true;
      await _captureLaunchPayload();
      return true;
    }

    // Fallback to launcher icon if custom drawable was stripped or unavailable.
    final initializedWithLauncher = await _tryInitializeWithIcon(
      '@mipmap/ic_launcher',
      darwinSettings,
    );

    if (initializedWithLauncher) {
      _useCustomNotificationIcons = false;
      _initialized = true;
      await _captureLaunchPayload();
      return true;
    }

    return false;
  }

  Future<bool> _tryInitializeWithIcon(
    String androidIcon,
    DarwinInitializationSettings darwinSettings,
  ) async {
    final initSettings = InitializationSettings(
      android: AndroidInitializationSettings(androidIcon),
      iOS: darwinSettings,
    );

    try {
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          dispatchTapPayload(response.payload);
        },
      );
      return true;
    } catch (e) {
      _logDebug('initialize($androidIcon) failed: $e');
      return false;
    }
  }

  Future<void> _captureLaunchPayload() async {
    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        final target = NotificationTapTarget.parse(payload);
        if (target != null) {
          _pendingTapTarget = target;
        }
      }
    } catch (e) {
      _logDebug('getNotificationAppLaunchDetails failed: $e');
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
    final ready = await initialize();
    if (!ready) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final alreadyEnabled = await androidPlugin?.areNotificationsEnabled();
        if (alreadyEnabled == true) {
          return true;
        }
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
    } catch (e) {
      _logDebug('requestPermission failed: $e');
      return false;
    }

    return true;
  }

  NotificationDetails _buildDailyReminderDetails({
    required bool useCustomIcons,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'volver_a_mi_daily_reminder',
        'Recordatorio diario',
        channelDescription:
            'Recordatorio amable para leer tu mensaje del día y registrar cómo te sientes.',
        icon: useCustomIcons ? _smallIconName : null,
        largeIcon: useCustomIcons
            ? const DrawableResourceAndroidBitmap(_largeIconName)
            : null,
        color: _accentColor,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  NotificationDetails _buildAdminUpdateDetails({required bool useCustomIcons}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'volver_a_mi_admin_updates',
        'Contenido diario del creador',
        channelDescription:
            'Avisos cuando el creador publica una frase del día, una lección o un video/post compartido hoy.',
        icon: useCustomIcons ? _smallIconName : null,
        largeIcon: useCustomIcons
            ? const DrawableResourceAndroidBitmap(_largeIconName)
            : null,
        color: _accentColor,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// Executes a schedule call with automatic fallback from `exactAllowWhileIdle`
  /// to `inexactAllowWhileIdle` if Android throws `exact_alarms_not_permitted`,
  /// and retries without custom icons if a release build lacks custom drawables.
  @visibleForTesting
  static Future<NotificationScheduleResult> scheduleWithFallback({
    required DailyScheduleExecutor execute,
    AndroidScheduleMode preferredMode =
        AndroidScheduleMode.inexactAllowWhileIdle,
    bool initialUseCustomIcons = true,
    void Function(String message)? onDebugLog,
  }) async {
    var mode = preferredMode;
    var useCustomIcons = initialUseCustomIcons;
    var usedInexactFallback = false;

    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await execute(mode, useCustomIcons: useCustomIcons);
        return NotificationScheduleResult.success(
          usedInexactFallback: usedInexactFallback,
        );
      } on PlatformException catch (e) {
        onDebugLog?.call(
          'zonedSchedule PlatformException(code=${e.code}, mode=$mode, customIcons=$useCustomIcons)',
        );
        final codeLower = e.code.toLowerCase();
        final msgLower = (e.message ?? '').toLowerCase();

        final isExactDenied =
            codeLower.contains('exact_alarms_not_permitted') ||
            msgLower.contains('exact_alarms_not_permitted') ||
            msgLower.contains('schedule_exact_alarm');

        if (isExactDenied &&
            mode != AndroidScheduleMode.inexactAllowWhileIdle) {
          mode = AndroidScheduleMode.inexactAllowWhileIdle;
          usedInexactFallback = true;
          continue;
        }

        final isIconIssue =
            codeLower.contains('invalid_icon') ||
            codeLower.contains('invalid_large_icon') ||
            msgLower.contains('ic_stat_mascot') ||
            msgLower.contains('ic_notification_mascot');

        if (isIconIssue && useCustomIcons) {
          useCustomIcons = false;
          continue;
        }

        if (isExactDenied) {
          return const NotificationScheduleResult.failure(
            failureReason: NotificationFailureReason.exactAlarmsNotPermitted,
            errorMessage:
                'Android bloqueó la programación de alarmas. Revisa el ahorro de batería para Volver a Mí.',
          );
        }

        if (isIconIssue) {
          return const NotificationScheduleResult.failure(
            failureReason: NotificationFailureReason.invalidIcon,
            errorMessage:
                'No se encontró el ícono de notificación en esta versión. Actualiza o reinstala la app.',
          );
        }

        return NotificationScheduleResult.failure(
          failureReason: NotificationFailureReason.unknown,
          errorMessage:
              'No se pudo programar el recordatorio (${e.code}). Intenta nuevamente.',
        );
      } catch (e) {
        onDebugLog?.call('zonedSchedule unexpected error: $e');
        return const NotificationScheduleResult.failure(
          failureReason: NotificationFailureReason.unknown,
          errorMessage:
              'Ocurrió un error interno al programar el recordatorio. Intenta nuevamente.',
        );
      }
    }

    return const NotificationScheduleResult.failure(
      failureReason: NotificationFailureReason.unknown,
      errorMessage:
          'No se pudo programar el recordatorio tras reintentar. Intenta nuevamente.',
    );
  }

  Future<NotificationScheduleResult> scheduleDailyReminder({
    required int hour,
    required int minute,
    AndroidScheduleMode preferredMode =
        AndroidScheduleMode.inexactAllowWhileIdle,
  }) async {
    final settings = ReminderSettings(
      enabled: true,
      hour: hour,
      minute: minute,
    );

    if (!isPlatformSupported) {
      await _saveSettings(settings);
      return const NotificationScheduleResult.success();
    }

    final initialized = await initialize();
    if (!initialized) {
      return const NotificationScheduleResult.failure(
        failureReason: NotificationFailureReason.initializationFailed,
        errorMessage:
            'No se pudo inicializar el servicio de notificaciones en este dispositivo.',
      );
    }

    final granted = await requestPermission();
    if (!granted) {
      return const NotificationScheduleResult.failure(
        failureReason: NotificationFailureReason.permissionDenied,
        errorMessage:
            'Permiso de notificaciones denegado. Actívalo en Ajustes de Android para Volver a Mí.',
      );
    }

    _ensureTimezones();
    final location = _resolveLocalLocation();
    tz.setLocalLocation(location);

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

    final result = await scheduleWithFallback(
      preferredMode: preferredMode,
      initialUseCustomIcons: _useCustomNotificationIcons,
      onDebugLog: _logDebug,
      execute: (mode, {required bool useCustomIcons}) async {
        final details = _buildDailyReminderDetails(
          useCustomIcons: useCustomIcons,
        );
        await _plugin.zonedSchedule(
          id: _dailyReminderId,
          title: 'Volver a Mí · Tu pausa de hoy',
          body:
              'Tómate un minuto para leer tu mensaje del día y registrar cómo te sientes.',
          scheduledDate: scheduled,
          notificationDetails: details,
          payload: 'quote',
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        if (!useCustomIcons) {
          _useCustomNotificationIcons = false;
        }
      },
    );

    if (result.isSuccess) {
      await _saveSettings(settings);
    }

    return result;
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
    } catch (e) {
      _logDebug('cancelDailyReminder failed: $e');
    }
  }

  Future<bool> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!isPlatformSupported) return false;
    final ready = await initialize();
    if (!ready) return false;

    final granted = await requestPermission();
    if (!granted) return false;

    for (final useCustom in [
      _useCustomNotificationIcons,
      if (_useCustomNotificationIcons) false,
    ]) {
      try {
        await _plugin.show(
          id: id,
          title: title,
          body: body,
          notificationDetails: _buildAdminUpdateDetails(
            useCustomIcons: useCustom,
          ),
          payload: payload,
        );
        if (!useCustom) {
          _useCustomNotificationIcons = false;
        }
        return true;
      } on PlatformException catch (e) {
        _logDebug('showInstantNotification failed (custom=$useCustom): ${e.code}');
        final codeLower = e.code.toLowerCase();
        if (!(codeLower.contains('invalid_icon') ||
            codeLower.contains('invalid_large_icon'))) {
          return false;
        }
      } catch (e) {
        _logDebug('showInstantNotification unexpected error: $e');
        return false;
      }
    }

    return false;
  }

  Future<void> notifyIfNewAdminContent({
    int? quoteId,
    String? quoteTitle,
    String? quoteBody,
    int? latestLessonId,
    String? lessonTitle,
    String? lessonBody,
    int? latestMediaId,
    String? mediaTitle,
    String? mediaPlatform,
    String? mediaBody,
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
            payload: 'quote:$quoteId',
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
            payload: 'lesson:$latestLessonId',
          );
        }
      }

      if (latestMediaId != null && latestMediaId > 0) {
        final lastMediaId = prefs.getInt(_prefLastNotifiedMediaIdKey);
        final resolvedBody = (mediaTitle != null && mediaTitle.trim().isNotEmpty)
            ? mediaTitle.trim()
            : (mediaBody?.trim() ?? '');
        if (lastMediaId != latestMediaId && resolvedBody.isNotEmpty) {
          await prefs.setInt(_prefLastNotifiedMediaIdKey, latestMediaId);
          final platform =
              (mediaPlatform != null && mediaPlatform.trim().isNotEmpty)
              ? mediaPlatform.trim()
              : 'Video';
          await showInstantNotification(
            id: _adminMediaNotificationId,
            title: 'Compartido hoy · $platform',
            body: resolvedBody,
            payload: 'media:$latestMediaId',
          );
        }
      }
    } catch (e) {
      _logDebug('notifyIfNewAdminContent error: $e');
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

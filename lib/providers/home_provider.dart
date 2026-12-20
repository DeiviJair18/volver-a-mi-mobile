import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/daily_checkin.dart';
import '../models/daily_message.dart';
import '../models/inspiration_item.dart';
import '../models/lesson.dart';
import '../services/daily_progress_service.dart';
import '../services/notification_service.dart';

class HomeProvider extends ChangeNotifier {
  HomeProvider(
    this._service, {
    DailyMessageModel? initialMessage,
    List<DailyCheckinModel> initialCheckins = const [],
    List<LessonModel> initialLessons = const [],
    List<InspirationItemModel> initialDailyMedia = const [],
    this.enableNotifications = true,
  }) : _dailyMessage = initialMessage,
       _checkins = List<DailyCheckinModel>.from(initialCheckins),
       _lessons = List<LessonModel>.from(initialLessons),
       _dailyMedia = List<InspirationItemModel>.from(initialDailyMedia);

  final DailyProgressService _service;
  final bool enableNotifications;

  DailyMessageModel? _dailyMessage;
  List<DailyCheckinModel> _checkins;
  List<LessonModel> _lessons;
  List<InspirationItemModel> _dailyMedia;
  NotificationTapTarget? _pendingNotificationTarget;
  bool _isLoading = false;
  bool _isSyncingUpdates = false;
  bool _isTogglingFavorite = false;
  bool _isSavingCheckin = false;
  String? _errorMessage;
  String? _checkinErrorMessage;

  DailyMessageModel? get dailyMessage => _dailyMessage;
  List<DailyCheckinModel> get checkins => List.unmodifiable(_checkins);
  List<LessonModel> get lessons => List.unmodifiable(_lessons);
  List<InspirationItemModel> get dailyMedia => List.unmodifiable(_dailyMedia);
  NotificationTapTarget? get pendingNotificationTarget =>
      _pendingNotificationTarget;

  void requestOpenNotificationTarget(NotificationTapTarget target) {
    _pendingNotificationTarget = target;
    notifyListeners();
  }

  NotificationTapTarget? consumeNotificationTarget() {
    final target = _pendingNotificationTarget;
    _pendingNotificationTarget = null;
    return target;
  }
  bool get isLoading => _isLoading;
  bool get isTogglingFavorite => _isTogglingFavorite;
  bool get isSavingCheckin => _isSavingCheckin;
  String? get errorMessage => _errorMessage;
  String? get checkinErrorMessage => _checkinErrorMessage;

  DailyCheckinModel? get latestCheckin =>
      _checkins.isNotEmpty ? _checkins.first : null;

  String get currentMood => latestCheckin?.mood ?? 'en_calma';

  void clearCheckinError() {
    if (_checkinErrorMessage != null) {
      _checkinErrorMessage = null;
      notifyListeners();
    }
  }

  void reset() {
    _dailyMessage = null;
    _checkins = [];
    _lessons = [];
    _dailyMedia = [];
    _pendingNotificationTarget = null;
    _errorMessage = null;
    _checkinErrorMessage = null;
    _isLoading = false;
    _isSyncingUpdates = false;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _service.getTodayMessage(),
        _service.getCheckins(limit: 14),
        _safeGetLessons(),
        _safeGetDailyMedia(),
      ]);
      _dailyMessage = results[0] as DailyMessageModel;
      _checkins = _sortedCheckins(results[1] as List<DailyCheckinModel>);
      _lessons = results[2] as List<LessonModel>;
      _dailyMedia = results[3] as List<InspirationItemModel>;
      await _notifyIfNewAdminContent();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar tu resumen de hoy.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Lightweight background sync used on resume and periodic checks so new
  /// admin quotes/lessons appear and trigger instant notifications cleanly.
  Future<void> syncAdminUpdates() async {
    if (_isLoading || _isSyncingUpdates) return;
    _isSyncingUpdates = true;

    try {
      final results = await Future.wait<dynamic>([
        _service.getTodayMessage(),
        _safeGetLessons(),
        _safeGetDailyMedia(),
      ]);
      final fetchedMessage = results[0] as DailyMessageModel;
      final fetchedLessons = results[1] as List<LessonModel>;
      final fetchedMedia = results[2] as List<InspirationItemModel>;

      final messageChanged =
          _dailyMessage?.id != fetchedMessage.id ||
          _dailyMessage?.message != fetchedMessage.message ||
          _dailyMessage?.title != fetchedMessage.title ||
          _dailyMessage?.source != fetchedMessage.source ||
          _dailyMessage?.adminQuoteId != fetchedMessage.adminQuoteId ||
          _dailyMessage?.isFavorite != fetchedMessage.isFavorite;

      final lessonsChanged =
          _lessonsSignature(_lessons) != _lessonsSignature(fetchedLessons);

      final mediaChanged =
          _mediaSignature(_dailyMedia) != _mediaSignature(fetchedMedia);

      _dailyMessage = fetchedMessage;
      _lessons = fetchedLessons;
      _dailyMedia = fetchedMedia;

      if (messageChanged || lessonsChanged || mediaChanged) {
        notifyListeners();
      }

      await _notifyIfNewAdminContent();
    } catch (_) {
      // Keep current dashboard intact during silent syncs.
    } finally {
      _isSyncingUpdates = false;
    }
  }

  String _lessonsSignature(List<LessonModel> items) => items
      .map((l) => '${l.id}|${l.title ?? ''}|${l.content}')
      .join(';;');

  String _mediaSignature(List<InspirationItemModel> items) => items
      .map(
        (m) =>
            '${m.id}|${m.title}|${m.url ?? ''}|${m.thumbnailUrl ?? ''}|${m.summary ?? ''}',
      )
      .join(';;');

  Future<List<LessonModel>> _safeGetLessons() async {
    try {
      return await _service.getLessons();
    } catch (_) {
      return _lessons;
    }
  }

  Future<List<InspirationItemModel>> _safeGetDailyMedia() async {
    try {
      return await _service.getDailyMedia();
    } catch (_) {
      return _dailyMedia;
    }
  }

  Future<void> _notifyIfNewAdminContent() async {
    if (!enableNotifications) return;

    final quote = _dailyMessage;
    final latestLesson = _lessons.isNotEmpty ? _lessons.first : null;
    final latestMedia = _dailyMedia.isNotEmpty ? _dailyMedia.first : null;

    await NotificationService.instance.notifyIfNewAdminContent(
      quoteId: (quote != null && quote.isFromAdmin) ? quote.adminQuoteId : null,
      quoteTitle: quote?.title,
      quoteBody: quote?.message,
      latestLessonId: latestLesson?.id,
      lessonTitle: latestLesson?.displayTitle,
      lessonBody: latestLesson?.content,
      latestMediaId: latestMedia?.id,
      mediaTitle: latestMedia?.title,
      mediaPlatform: latestMedia?.platformLabel,
      mediaBody: latestMedia?.summary,
    );
  }

  Future<void> toggleFavorite() async {
    final current = _dailyMessage;
    if (current == null || _isTogglingFavorite) return;

    _isTogglingFavorite = true;
    _dailyMessage = current.copyWith(isFavorite: !current.isFavorite);
    notifyListeners();

    try {
      _dailyMessage = await _service.toggleFavorite(current.id);
    } on ApiException catch (e) {
      _dailyMessage = current;
      _errorMessage = e.message;
    } catch (_) {
      _dailyMessage = current;
      _errorMessage = 'No pudimos actualizar tu favorito.';
    } finally {
      _isTogglingFavorite = false;
      notifyListeners();
    }
  }

  Future<bool> saveCheckin({required String mood, String? note}) async {
    _isSavingCheckin = true;
    _checkinErrorMessage = null;
    notifyListeners();

    try {
      final saved = await _service.storeCheckin(
        mood: mood,
        note: note,
        checkinDate: DateTime.now(),
      );
      final updated = List<DailyCheckinModel>.from(_checkins);
      final existingIndex = updated.indexWhere(
        (c) =>
            c.id == saved.id ||
            (c.checkinDate != null &&
                saved.checkinDate != null &&
                c.checkinDate!.year == saved.checkinDate!.year &&
                c.checkinDate!.month == saved.checkinDate!.month &&
                c.checkinDate!.day == saved.checkinDate!.day),
      );
      if (existingIndex >= 0) {
        updated[existingIndex] = saved;
      } else {
        updated.insert(0, saved);
      }
      _checkins = _sortedCheckins(updated);
      _isSavingCheckin = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _checkinErrorMessage = e.message;
      _isSavingCheckin = false;
      notifyListeners();
      return false;
    } catch (_) {
      _checkinErrorMessage =
          'No pudimos guardar cómo te sientes. Verifica tu conexión e intenta nuevamente.';
      _isSavingCheckin = false;
      notifyListeners();
      return false;
    }
  }

  List<DailyCheckinModel> _sortedCheckins(List<DailyCheckinModel> list) {
    final copy = List<DailyCheckinModel>.from(list);
    copy.sort((a, b) {
      final dateA = a.checkinDate ?? a.createdAt ?? DateTime(2000);
      final dateB = b.checkinDate ?? b.createdAt ?? DateTime(2000);
      return dateB.compareTo(dateA);
    });
    return copy;
  }
}

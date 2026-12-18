import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/daily_checkin.dart';
import '../models/daily_message.dart';
import '../services/daily_progress_service.dart';

class HomeProvider extends ChangeNotifier {
  HomeProvider(
    this._service, {
    DailyMessageModel? initialMessage,
    List<DailyCheckinModel> initialCheckins = const [],
  }) : _dailyMessage = initialMessage,
       _checkins = List<DailyCheckinModel>.from(initialCheckins);

  final DailyProgressService _service;

  DailyMessageModel? _dailyMessage;
  List<DailyCheckinModel> _checkins;
  bool _isLoading = false;
  bool _isTogglingFavorite = false;
  bool _isSavingCheckin = false;
  String? _errorMessage;

  DailyMessageModel? get dailyMessage => _dailyMessage;
  List<DailyCheckinModel> get checkins => List.unmodifiable(_checkins);
  bool get isLoading => _isLoading;
  bool get isTogglingFavorite => _isTogglingFavorite;
  bool get isSavingCheckin => _isSavingCheckin;
  String? get errorMessage => _errorMessage;

  DailyCheckinModel? get latestCheckin =>
      _checkins.isNotEmpty ? _checkins.first : null;

  String get currentMood => latestCheckin?.mood ?? 'en_calma';

  void reset() {
    _dailyMessage = null;
    _checkins = [];
    _errorMessage = null;
    _isLoading = false;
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
      ]);
      _dailyMessage = results[0] as DailyMessageModel;
      _checkins = results[1] as List<DailyCheckinModel>;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar tu resumen de hoy.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await _service.storeCheckin(mood: mood, note: note);
      final existingIndex = _checkins.indexWhere((c) => c.id == saved.id);
      if (existingIndex >= 0) {
        _checkins[existingIndex] = saved;
      } else {
        _checkins.insert(0, saved);
      }
      _isSavingCheckin = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isSavingCheckin = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos guardar cómo te sientes.';
      _isSavingCheckin = false;
      notifyListeners();
      return false;
    }
  }
}

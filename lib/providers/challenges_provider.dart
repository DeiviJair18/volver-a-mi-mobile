import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../services/challenges_service.dart';

export '../services/challenges_service.dart' show ChallengeItem, ChallengesBundle;

class ChallengesProvider extends ChangeNotifier {
  ChallengesProvider({
    this._service,
    Set<int>? initialCompletedDays,
    List<ChallengeItem>? initialItems,
    String initialSource = 'default',
    this.enablePersistence = true,
  }) : _completedDays = Set<int>.from(initialCompletedDays ?? const {}),
       _items = _mergeWithFallback(initialItems),
       _source = initialSource {
    if (initialItems != null && initialCompletedDays == null) {
      for (final item in _items) {
        if (item.isCompleted) {
          _completedDays.add(item.day);
        }
      }
    }
  }

  static const String _storageKeyPrefix =
      'volver_a_mi_completed_challenge_days';
  static const List<int> milestones = [15, 30, 45, 60, 75, 90];

  static const List<ChallengeItem> fifteenDayPlan = [
    ChallengeItem(
      day: 1,
      title: 'Pausa y agua',
      description:
          'Toma un vaso de agua despacio y suelta los hombros por 30 segundos.',
    ),
    ChallengeItem(
      day: 2,
      title: 'Sin revisar redes',
      description:
          'Regálate 3 horas hoy sin buscar noticias ni perfiles del pasado.',
    ),
    ChallengeItem(
      day: 3,
      title: 'Caminata breve',
      description:
          'Sal a caminar 10 minutos prestando atención al aire y a tus pasos.',
    ),
    ChallengeItem(
      day: 4,
      title: 'Tres cosas tuyas',
      description:
          'Escribe 3 cosas pequeñas que hoy sí dependen únicamente de ti.',
    ),
    ChallengeItem(
      day: 5,
      title: 'Música que calma',
      description:
          'Escucha 10 minutos de música nueva que no te conecte con recuerdos tristes.',
    ),
    ChallengeItem(
      day: 6,
      title: 'Límite amoroso',
      description:
          'Respira profundo tres veces si sientes el impulso de escribirle.',
    ),
    ChallengeItem(
      day: 7,
      title: 'Vínculo real',
      description:
          'Envía un mensaje cariñoso a alguien que suma tranquilidad a tu vida.',
    ),
    ChallengeItem(
      day: 8,
      title: 'Espacio ordenado',
      description:
          'Ordena un rincón de tu habitación para sentir aire renovado.',
    ),
    ChallengeItem(
      day: 9,
      title: 'Autocompasión',
      description:
          'Háblate hoy como le hablarías a una persona muy querida que está sanando.',
    ),
    ChallengeItem(
      day: 10,
      title: 'Descanso sin pantallas',
      description:
          'Deja el teléfono 20 minutos antes de dormir y respira con calma.',
    ),
    ChallengeItem(
      day: 11,
      title: 'Gusto pequeño',
      description:
          'Prepárate tu bebida favorita o date un detalle sencillo solo para ti.',
    ),
    ChallengeItem(
      day: 12,
      title: 'Carta que no se envía',
      description:
          'Anota en 3 líneas lo que necesitas soltar esta semana y déjalo ir.',
    ),
    ChallengeItem(
      day: 13,
      title: 'Movimiento suave',
      description:
          'Estira cuello, espalda y brazos durante 5 minutos para liberar tensión.',
    ),
    ChallengeItem(
      day: 14,
      title: 'Reconoce tu avance',
      description:
          'Piensa en algo que hace dos semanas dolía más y hoy manejas mejor.',
    ),
    ChallengeItem(
      day: 15,
      title: 'Celebra tu hito',
      description:
          'Llegaste al día 15: felicítate por elegirte cada día con constancia.',
    ),
  ];

  final ChallengesService? _service;
  final bool enablePersistence;
  final Set<int> _completedDays;
  List<ChallengeItem> _items;
  String _source;
  int? _currentUserId;
  bool _loaded = false;
  bool _isLoading = false;
  bool _isRegenerating = false;
  String? _errorMessage;

  Set<int> get completedDays => Set<int>.unmodifiable(_completedDays);
  List<ChallengeItem> get items => List<ChallengeItem>.unmodifiable(_items);
  String get source => _source;
  bool get isPersonalized => _source == 'ai';
  bool get isLoading => _isLoading;
  bool get isRegenerating => _isRegenerating;
  String? get errorMessage => _errorMessage;
  int get completedCount => _completedDays.length;
  int completedCountUpTo(int maxDay) =>
      _completedDays.where((d) => d >= 1 && d <= maxDay).length;
  bool get isLoaded => _loaded;
  int? get currentUserId => _currentUserId;

  static List<ChallengeItem> _mergeWithFallback(List<ChallengeItem>? remote) {
    if (remote == null || remote.isEmpty) {
      return List<ChallengeItem>.from(fifteenDayPlan);
    }
    final byDay = {for (final item in remote) item.day: item};
    return [
      for (final fallback in fifteenDayPlan) byDay[fallback.day] ?? fallback,
    ];
  }

  String _storageKeyFor(int? userId) => userId != null
      ? '${_storageKeyPrefix}_u_$userId'
      : '${_storageKeyPrefix}_guest';

  ChallengeItem challengeForDay(int day) {
    final safeIndex = (day - 1).clamp(0, _items.length - 1);
    return _items[safeIndex];
  }

  bool isCompleted(int day) => _completedDays.contains(day);

  void reset() {
    _completedDays.clear();
    _items = List<ChallengeItem>.from(fifteenDayPlan);
    _source = 'default';
    _currentUserId = null;
    _loaded = false;
    _isLoading = false;
    _isRegenerating = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> load({int? userId, bool force = false}) async {
    final userChanged = _currentUserId != userId;
    final switchingBetweenUsers =
        _currentUserId != null && _currentUserId != userId;
    if (!force && _loaded && !userChanged) return;

    _currentUserId = userId;
    _loaded = true;
    _errorMessage = null;

    if (switchingBetweenUsers) {
      _items = List<ChallengeItem>.from(fifteenDayPlan);
      _source = 'default';
      _completedDays.clear();
    }

    if (enablePersistence) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getStringList(_storageKeyFor(userId)) ?? const [];
        _completedDays
          ..clear()
          ..addAll(saved.map(int.tryParse).whereType<int>());
      } catch (_) {
        // Keep in-memory state if preferences are unavailable.
      }
    }

    if (_service == null || (userId == null && !force)) {
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final bundle = await _service.getChallenges();
      if (bundle.items.isNotEmpty) {
        _applyRemoteBundle(bundle);
        await _persist();
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      // Offline / network fallback: keep cached local state silently.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> regenerate({bool resetProgress = false}) async {
    if (_service == null || _isRegenerating) return false;

    _isRegenerating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final bundle = await _service.generateChallenges(
        resetProgress: resetProgress,
      );
      if (bundle.items.isNotEmpty) {
        _applyRemoteBundle(bundle);
        await _persist();
      }
      _isRegenerating = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isRegenerating = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos actualizar tus retos en este momento.';
      _isRegenerating = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleDay(int day) async {
    final nextCompleted = !_completedDays.contains(day);
    if (nextCompleted) {
      _completedDays.add(day);
    } else {
      _completedDays.remove(day);
    }
    _syncItemCompletionFlag(day, nextCompleted);
    notifyListeners();
    await _persist();

    final item = challengeForDay(day);
    final challengeId = item.id;
    if (_service == null || challengeId == null) return;

    try {
      final updated = await _service.toggleChallenge(challengeId);
      if (updated.isCompleted) {
        _completedDays.add(updated.day);
      } else {
        _completedDays.remove(updated.day);
      }
      final idx = _items.indexWhere((e) => e.day == updated.day);
      if (idx >= 0) {
        _items[idx] = updated;
      }
      await _persist();
      notifyListeners();
    } catch (_) {
      // Keep local optimistic toggle if offline.
    }
  }

  Future<void> markCompleted(int day) async {
    if (_completedDays.contains(day)) return;
    await toggleDay(day);
  }

  void _applyRemoteBundle(ChallengesBundle bundle) {
    _items = _mergeWithFallback(bundle.items);
    _source = bundle.source;
    _completedDays
      ..clear()
      ..addAll(bundle.items.where((item) => item.isCompleted).map((i) => i.day));
  }

  void _syncItemCompletionFlag(int day, bool completed) {
    final idx = _items.indexWhere((e) => e.day == day);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(isCompleted: completed);
    }
  }

  Future<void> _persist() async {
    if (!enablePersistence) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _completedDays.toList()..sort();
      await prefs.setStringList(
        _storageKeyFor(_currentUserId),
        list.map((d) => d.toString()).toList(),
      );
    } catch (_) {
      // Ignore persistence errors safely.
    }
  }
}

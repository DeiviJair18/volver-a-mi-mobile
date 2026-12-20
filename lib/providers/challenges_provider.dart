import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChallengeItem {
  const ChallengeItem({
    required this.day,
    required this.title,
    required this.description,
  });

  final int day;
  final String title;
  final String description;
}

class ChallengesProvider extends ChangeNotifier {
  ChallengesProvider({
    Set<int>? initialCompletedDays,
    this.enablePersistence = true,
  }) : _completedDays = Set<int>.from(initialCompletedDays ?? const {});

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

  final bool enablePersistence;
  final Set<int> _completedDays;
  int? _currentUserId;
  bool _loaded = false;

  Set<int> get completedDays => Set<int>.unmodifiable(_completedDays);
  int get completedCount => _completedDays.length;
  int completedCountUpTo(int maxDay) =>
      _completedDays.where((d) => d >= 1 && d <= maxDay).length;
  bool get isLoaded => _loaded;
  int? get currentUserId => _currentUserId;

  String _storageKeyFor(int? userId) => userId != null
      ? '${_storageKeyPrefix}_u_$userId'
      : '${_storageKeyPrefix}_guest';

  ChallengeItem challengeForDay(int day) {
    final safeIndex = (day - 1).clamp(0, fifteenDayPlan.length - 1);
    return fifteenDayPlan[safeIndex];
  }

  bool isCompleted(int day) => _completedDays.contains(day);

  void reset() {
    _completedDays.clear();
    _currentUserId = null;
    _loaded = false;
    notifyListeners();
  }

  Future<void> load({int? userId}) async {
    if (_loaded && _currentUserId == userId) return;
    _currentUserId = userId;
    _loaded = true;

    if (!enablePersistence) {
      notifyListeners();
      return;
    }

    _completedDays.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_storageKeyFor(userId)) ?? const [];
      _completedDays.addAll(saved.map(int.tryParse).whereType<int>());
    } catch (_) {
      // Keep in-memory state if preferences are unavailable.
    }
    notifyListeners();
  }

  Future<void> toggleDay(int day) async {
    if (_completedDays.contains(day)) {
      _completedDays.remove(day);
    } else {
      _completedDays.add(day);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> markCompleted(int day) async {
    if (_completedDays.contains(day)) return;
    _completedDays.add(day);
    notifyListeners();
    await _persist();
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

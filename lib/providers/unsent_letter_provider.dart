import 'package:flutter/foundation.dart';

import '../models/unsent_letter.dart';
import '../services/unsent_letter_service.dart';

class UnsentLetterProvider extends ChangeNotifier {
  UnsentLetterProvider(
    this._service, {
    List<UnsentLetterModel> initialLetters = const [],
  }) : _letters = List<UnsentLetterModel>.from(initialLetters);

  final UnsentLetterService _service;

  List<UnsentLetterModel> _letters;
  int? _loadedUserId;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<UnsentLetterModel> get letters => List.unmodifiable(_letters);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<void> load({required int? userId, bool force = false}) async {
    if (!force && _loadedUserId == userId && !_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _letters = await _service.loadLetters(userId: userId);
      _loadedUserId = userId;
    } catch (_) {
      _errorMessage = 'No pudimos abrir tus cartas privadas en este momento.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UnsentLetterModel?> saveLetter({
    required int? userId,
    String? title,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return null;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await _service.saveLetter(
        userId: userId,
        title: title,
        content: trimmed,
      );
      _letters = [saved, ..._letters];
      _loadedUserId = userId;
      return saved;
    } catch (_) {
      _errorMessage = 'No pudimos guardar tu carta en el almacenamiento seguro.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteLetter({
    required int? userId,
    required String letterId,
  }) async {
    try {
      await _service.deleteLetter(userId: userId, letterId: letterId);
      _letters = _letters.where((l) => l.id != letterId).toList();
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'No pudimos eliminar la carta.';
      notifyListeners();
      return false;
    }
  }

  Future<void> clearUserLetters({required int? userId}) async {
    await _service.clearUserLetters(userId: userId);
    reset();
  }

  void reset() {
    _letters = [];
    _loadedUserId = null;
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    notifyListeners();
  }
}

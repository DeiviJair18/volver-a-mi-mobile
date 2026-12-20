import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/story_chapter.dart';
import '../services/story_service.dart';

class StoryProvider extends ChangeNotifier {
  StoryProvider(
    this._service, {
    List<StoryChapterModel> initialChapters = const [],
  }) : _chapters = List<StoryChapterModel>.from(initialChapters);

  final StoryService _service;

  List<StoryChapterModel> _chapters;
  bool _isLoading = false;
  String? _errorMessage;

  List<StoryChapterModel> get chapters => List.unmodifiable(_chapters);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void reset() {
    _chapters = [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadChapters({bool force = false}) async {
    if (_chapters.isNotEmpty && !force) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _chapters = await _service.getChapters();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar los capítulos de la historia.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

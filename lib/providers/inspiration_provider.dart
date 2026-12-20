import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/inspiration_item.dart';
import '../services/inspiration_service.dart';

class InspirationProvider extends ChangeNotifier {
  InspirationProvider(
    this._service, {
    List<InspirationItemModel> initialItems = const [],
  }) : _items = List<InspirationItemModel>.from(initialItems);

  final InspirationService _service;

  List<InspirationItemModel> _items;
  String? _selectedType; // null = Todo, 'story', 'video', 'channel'
  bool _isLoading = false;
  String? _errorMessage;

  List<InspirationItemModel> get items => List.unmodifiable(_items);
  String? get selectedType => _selectedType;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  InspirationItemModel? get featuredItem {
    for (final item in _items) {
      if (item.isFeatured) return item;
    }
    return null;
  }

  List<InspirationItemModel> get regularItems {
    final featured = featuredItem;
    if (featured == null) return List.unmodifiable(_items);
    return _items.where((i) => i.id != featured.id).toList();
  }

  void reset() {
    _items = [];
    _selectedType = null;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> selectType(String? type) async {
    if (_selectedType == type && _items.isNotEmpty) return;
    _selectedType = type;
    await loadItems();
  }

  Future<void> loadItems() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _service.getItems(type: _selectedType);
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'No pudimos cargar los relatos y videos recomendados.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<InspirationItemModel?> fetchDetail(int id) async {
    try {
      final detailed = await _service.getItemDetail(id);
      final idx = _items.indexWhere((item) => item.id == id);
      if (idx >= 0) {
        _items[idx] = detailed;
        notifyListeners();
      }
      return detailed;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    }
  }
}

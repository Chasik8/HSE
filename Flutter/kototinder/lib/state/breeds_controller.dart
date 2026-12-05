import 'package:flutter/foundation.dart';

import '../api/cat_api.dart';
import '../models/breed.dart';

/// Каталог пород. Загружается один раз, после ошибки список не теряется.
class BreedsController extends ChangeNotifier {
  BreedsController(this._api);

  final CatApi _api;

  List<Breed> _breeds = const [];
  bool _loading = false;
  CatApiException? _error;
  bool _disposed = false;

  List<Breed> get breeds => _breeds;
  bool get isLoading => _loading;
  CatApiException? get error => _error;

  /// Полная порода из каталога: в ответе /images/search нет веса и роста.
  Breed? byId(String id) {
    for (final breed in _breeds) {
      if (breed.id == id) return breed;
    }
    return null;
  }

  /// Вызывается при открытии вкладки, повторно ничего не грузит.
  void ensureLoaded() {
    if (_breeds.isEmpty && !_loading && _error == null) load();
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    _notify();
    try {
      _breeds = await _api.fetchBreeds();
    } on CatApiException catch (e) {
      _error = e;
    } finally {
      _loading = false;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

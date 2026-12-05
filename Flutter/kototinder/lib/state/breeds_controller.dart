import 'package:flutter/foundation.dart';

import '../api/cat_api.dart';
import '../models/breed.dart';
import 'min_loading.dart';

/// Каталог пород. Загружается один раз, после ошибки список не теряется.
class BreedsController extends ChangeNotifier {
  BreedsController(this._api);

  final CatApi _api;

  List<Breed> _breeds = const [];
  bool _loading = false;
  CatApiException? _error;

  List<Breed> get breeds => _breeds;
  CatApiException? get error => _error;

  /// Полная порода из каталога: в ответе /images/search нет веса и роста.
  Breed? byId(String id) {
    for (final breed in _breeds) {
      if (breed.id == id) return breed;
    }
    return null;
  }

  /// Вызывается при открытии вкладки: грузит, если списка ещё нет (в том числе после ошибки).
  void ensureLoaded() {
    if (_breeds.isEmpty && !_loading) load();
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    final watch = Stopwatch()..start();
    try {
      _breeds = await _api.fetchBreeds();
    } on CatApiException catch (e) {
      await keepLoadingAtLeast(watch);
      _error = e;
    } finally {
      _loading = false;
    }
    notifyListeners();
  }
}

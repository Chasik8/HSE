import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../api/cat_api.dart';
import '../models/cat.dart';
import '../storage/app_store.dart';
import 'min_loading.dart';

/// Почему у котов нет пород: о ключе сообщаем прямо на главном экране.
enum KeyProblem { missing, rejected }

/// Текущий кот, очередь следующих и счётчик лайков.
class SwipeController extends ChangeNotifier {
  SwipeController(this._api, this._store);

  static const _prefetchBelow = 3;

  final CatApi _api;
  final AppStore _store;
  final Queue<Cat> _queue = Queue();
  final Set<String> _seen = {};

  Cat? _current;
  int _likes = 0;
  bool _fetching = false;
  bool _breedsMissing = false;
  CatApiException? _error;

  Cat? get current => _current;
  Cat? get next => _queue.isEmpty ? null : _queue.first;
  int get likes => _likes;

  /// Без ключа или с неверным ключом `has_breeds=1` всё равно отвечает 200, но без пород.
  KeyProblem? get keyProblem {
    if (_api.apiKey.isEmpty) return KeyProblem.missing;
    return _breedsMissing ? KeyProblem.rejected : null;
  }

  CatApiException? get error => _current == null ? _error : null;

  Future<void> start() async {
    try {
      _likes = await _store.readLikes();
    } on Exception catch (e) {
      // Без сохранённого счётчика приложение работает, просто считает с нуля.
      debugPrint('Не удалось прочитать лайки: $e');
    }
    await _fetch();
  }

  Future<void> retry() => _fetch();

  void like() {
    if (_current == null) return;
    _likes++;
    _store.writeLikes(_likes).catchError((Object e) {
      debugPrint('Не удалось сохранить лайки: $e');
    });
    _advance();
  }

  void dislike() {
    if (_current == null) return;
    _advance();
  }

  void _advance() {
    _current = _queue.isEmpty ? null : _queue.removeFirst();
    notifyListeners();
    if (_queue.length < _prefetchBelow) _fetch();
  }

  Future<void> _fetch() async {
    if (_fetching) return;
    _fetching = true;
    _error = null;
    notifyListeners();
    final watch = Stopwatch()..start();
    try {
      final cats = await _api.fetchCats();
      _breedsMissing = cats.every((cat) => cat.breed == null);
      // API иногда повторяет котов. Если новых нет, лучше повтор, чем пустой экран.
      final fresh = cats.where((cat) => _seen.add(cat.id)).toList();
      _queue.addAll(fresh.isEmpty && _queue.isEmpty ? cats : fresh);
    } on CatApiException catch (e) {
      // Ошибка фоновой подгрузки видна, только когда показывать уже нечего.
      if (_current == null) await keepLoadingAtLeast(watch);
      _error = e;
    } finally {
      _fetching = false;
    }
    if (_current == null && _queue.isNotEmpty) {
      _current = _queue.removeFirst();
      _error = null;
    }
    notifyListeners();
  }
}

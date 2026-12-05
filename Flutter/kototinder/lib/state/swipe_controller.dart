import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../api/cat_api.dart';
import '../models/cat.dart';
import '../storage/app_store.dart';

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
  CatApiException? _error;
  bool _disposed = false;

  Cat? get current => _current;
  Cat? get next => _queue.isEmpty ? null : _queue.first;
  int get likes => _likes;

  /// Без ключа API присылает котов без породы, экран об этом предупреждает.
  bool get missingKey => _api.apiKey.isEmpty;
  CatApiException? get error => _current == null ? _error : null;
  bool get isLoading => _current == null && _fetching;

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
    _notify();
    if (_queue.length < _prefetchBelow) _fetch();
  }

  Future<void> _fetch() async {
    if (_fetching) return;
    _fetching = true;
    _error = null;
    _notify();
    try {
      final cats = await _api.fetchCats();
      // API иногда повторяет котов. Если новых нет, лучше повтор, чем пустой экран.
      final fresh = cats.where((cat) => _seen.add(cat.id)).toList();
      _queue.addAll(fresh.isEmpty && _queue.isEmpty ? cats : fresh);
    } on CatApiException catch (e) {
      // Ошибка фоновой подгрузки видна, только когда показывать уже нечего.
      _error = e;
    } finally {
      _fetching = false;
    }
    if (_current == null && _queue.isNotEmpty) {
      _current = _queue.removeFirst();
      _error = null;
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

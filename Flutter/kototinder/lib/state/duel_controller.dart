import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../api/cat_api.dart';
import '../models/cat.dart';
import '../models/rated_cat.dart';
import '../storage/app_store.dart';
import 'elo.dart';
import 'min_loading.dart';

/// Режим "Дуэль": пары котов, рейтинг Эло и подбор кота.
class DuelController extends ChangeNotifier {
  DuelController(this._api, this._store, {Random? random})
    : _random = random ?? Random();

  static const matchWins = 3;
  static const matchRating = 1040.0;
  static const returnEvery = 3;
  static const _poolLimit = 200;

  final CatApi _api;
  final AppStore _store;
  final Random _random;

  final Map<String, RatedCat> _pool = {};
  final Queue<Cat> _fresh = Queue();
  Set<String> _lastPair = const {};

  (RatedCat, RatedCat)? _pair;
  int _played = 0;
  bool _fetching = false;
  CatApiException? _error;
  RatedCat? _match;
  bool _started = false;

  (RatedCat, RatedCat)? get pair => _pair;
  int get played => _played;
  CatApiException? get error => _pair == null ? _error : null;

  /// Кот, который только что набрал нужный рейтинг. Экран показывает его один раз.
  RatedCat? takeMatch() {
    final match = _match;
    _match = null;
    return match;
  }

  List<RatedCat> get top {
    final rated = _pool.values.where((cat) => cat.games > 0).toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return rated.take(10).toList();
  }

  /// Породы по среднему рейтингу их котов.
  List<(String, double)> get favoriteBreeds {
    final byBreed = <String, List<double>>{};
    for (final cat in _pool.values) {
      final breed = cat.breedName;
      if (breed == null || cat.games == 0) continue;
      byBreed.putIfAbsent(breed, () => []).add(cat.rating);
    }
    final result = [
      for (final MapEntry(:key, :value) in byBreed.entries)
        (key, value.reduce((a, b) => a + b) / value.length),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return result.take(5).toList();
  }

  /// Дуэль стартует при первом открытии вкладки, а не при запуске приложения.
  /// Если прошлая загрузка упала, повторное открытие вкладки пробует снова.
  Future<void> ensureStarted() async {
    if (_started) {
      if (_pair == null && _error != null) await _nextPair();
      return;
    }
    _started = true;
    await _restore();
    await _nextPair();
  }

  Future<void> retry() => _nextPair();

  void choose(RatedCat winner) {
    final pair = _pair;
    if (pair == null) return;
    final RatedCat loser;
    if (identical(winner, pair.$1)) {
      loser = pair.$2;
    } else if (identical(winner, pair.$2)) {
      loser = pair.$1;
    } else {
      return;
    }

    final delta = eloDelta(winner: winner.rating, loser: loser.rating);
    winner
      ..rating += delta
      ..wins += 1
      ..games += 1;
    loser
      ..rating -= delta
      ..games += 1;
    _pool[winner.id] = winner;
    _pool[loser.id] = loser;
    if (!winner.matched &&
        winner.wins >= matchWins &&
        winner.rating >= matchRating) {
      winner.matched = true;
      _match = winner;
    }

    _played++;
    _lastPair = {winner.id, loser.id};
    _pair = null;
    _save();
    notifyListeners();
    _nextPair();
  }

  void reset() {
    // Пара на экране тоже начинает с нуля, иначе старый рейтинг вернётся в пул.
    final pair = _pair;
    if (pair != null) {
      for (final cat in [pair.$1, pair.$2]) {
        cat
          ..rating = RatedCat.startRating
          ..wins = 0
          ..games = 0
          ..matched = false;
      }
    }
    _pool.clear();
    _played = 0;
    _lastPair = const {};
    _match = null;
    _save();
    notifyListeners();
  }

  Future<void> _nextPair() async {
    if (_fetching || _pair != null) return;
    // Каждый третий раунд один кот возвращается, чтобы его рейтинг уточнялся.
    final returning = (_played + 1) % returnEvery == 0
        ? _pickReturning()
        : null;
    final need = returning == null ? 2 : 1;

    if (_fresh.length < need) {
      _fetching = true;
      _error = null;
      notifyListeners();
      final watch = Stopwatch()..start();
      try {
        for (var attempt = 0; attempt < 3 && _fresh.length < need; attempt++) {
          final cats = await _api.fetchCats();
          final queued = _fresh.map((cat) => cat.id).toSet();
          _fresh.addAll(
            cats.where(
              (cat) => !_pool.containsKey(cat.id) && queued.add(cat.id),
            ),
          );
        }
        if (_fresh.length < need) {
          await keepLoadingAtLeast(watch);
          _error = const CatApiException(CatApiError.empty);
        }
      } on CatApiException catch (e) {
        await keepLoadingAtLeast(watch);
        _error = e;
      } finally {
        _fetching = false;
      }
      if (_fresh.length < need) {
        notifyListeners();
        return;
      }
    }

    final first = RatedCat.fromCat(_fresh.removeFirst());
    final second = returning ?? RatedCat.fromCat(_fresh.removeFirst());
    // Порядок случайный, чтобы вернувшийся кот не стоял всегда на одном месте.
    _pair = _random.nextBool() ? (first, second) : (second, first);
    _error = null;
    notifyListeners();
  }

  RatedCat? _pickReturning() {
    final candidates = _pool.values
        .where((cat) => cat.games > 0 && !_lastPair.contains(cat.id))
        .toList();
    if (candidates.isEmpty) return null;
    // Сначала ещё не подобранные, среди них самый сильный.
    candidates.sort((a, b) {
      if (a.matched != b.matched) return a.matched ? 1 : -1;
      return b.rating.compareTo(a.rating);
    });
    return candidates.first;
  }

  Future<void> _restore() async {
    try {
      final raw = await _store.readDuel();
      if (raw == null) return;
      final json = jsonDecode(raw);
      if (json is! List) throw const FormatException('duel is not a list');
      for (final item in json) {
        if (item is! Map<String, dynamic>) continue;
        final cat = RatedCat.fromJson(item);
        _pool[cat.id] = cat;
      }
      _played = _pool.values.fold(0, (sum, cat) => sum + cat.games) ~/ 2;
    } on Exception catch (e) {
      // Битые сохранения не мешают играть, начинаем с чистого рейтинга.
      debugPrint('Не удалось прочитать рейтинги дуэлей: $e');
      _pool.clear();
    }
  }

  void _save() {
    if (_pool.length > _poolLimit) {
      final weakest = _pool.values.where((cat) => !cat.matched).toList()
        ..sort((a, b) => a.rating.compareTo(b.rating));
      for (final cat in weakest.take(_pool.length - _poolLimit)) {
        _pool.remove(cat.id);
      }
    }
    final json = jsonEncode([for (final cat in _pool.values) cat.toJson()]);
    _store.writeDuel(json).catchError((Object e) {
      debugPrint('Не удалось сохранить рейтинги дуэлей: $e');
    });
  }
}

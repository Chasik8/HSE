import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kototinder/api/cat_api.dart';
import 'package:kototinder/state/breeds_controller.dart';
import 'package:kototinder/state/duel_controller.dart';
import 'package:kototinder/state/elo.dart';
import 'package:kototinder/state/swipe_controller.dart';

import 'fakes.dart';

/// Ошибка показывается не раньше чем через 0,5 с после начала загрузки.
Future<void> waitForErrorScreen() =>
    Future<void>.delayed(const Duration(milliseconds: 600));

void main() {
  group('SwipeController', () {
    test('лайк добавляет ровно один и показывает следующего', () async {
      final server = ScriptedServer()
        ..reply([for (var i = 0; i < 5; i++) catJson('c$i')]);
      final store = MemoryStore();
      final swipe = SwipeController(server.api(), store);
      await swipe.start();

      expect(swipe.current?.id, 'c0');
      swipe.like();
      expect(swipe.likes, 1);
      expect(swipe.current?.id, 'c1');
      expect(store.likes, 1);

      swipe.dislike();
      expect(swipe.likes, 1);
      expect(swipe.current?.id, 'c2');
    });

    test('без сети загрузка видна хотя бы полсекунды, потом ошибка', () async {
      final server = ScriptedServer()..fail(const SocketException('offline'));
      final swipe = SwipeController(server.api(), MemoryStore());
      final started = swipe.start();
      await pumpEventQueue();
      expect(swipe.error, isNull, reason: 'ошибка не должна мелькнуть сразу');
      await started;
      expect(swipe.error?.type, CatApiError.network);
    });

    test(
      'котов без пород при заданном ключе считаем отказом в ключе',
      () async {
        final server = ScriptedServer()
          ..reply([catJson('a'), catJson('b')])
          ..reply([catJson('c', breed: 'C')]);
        final swipe = SwipeController(server.api(), MemoryStore());
        await swipe.start();
        expect(swipe.keyProblem, KeyProblem.rejected);

        swipe.like();
        swipe.like();
        await pumpEventQueue();
        expect(swipe.current?.breed?.name, 'C');
        expect(swipe.keyProblem, isNull);
      },
    );

    test('счётчик восстанавливается после перезапуска', () async {
      final server = ScriptedServer()..reply([catJson('a')]);
      final store = MemoryStore()..likes = 7;
      final swipe = SwipeController(server.api(), store);
      await swipe.start();
      expect(swipe.likes, 7);
    });

    test('ошибка показывается и повтор сохраняет счётчик', () async {
      final server = ScriptedServer()
        ..reply([catJson('a')])
        ..fail(const SocketException('offline'))
        ..fail(const SocketException('offline'))
        ..reply([catJson('b')]);
      final swipe = SwipeController(server.api(), MemoryStore());
      await swipe.start();
      swipe.like();
      await waitForErrorScreen();

      // Очередь пуста, подгрузка не удалась: виден экран ошибки.
      expect(swipe.current, isNull);
      swipe.like();
      expect(swipe.likes, 1, reason: 'без кота лайк не считается');
      expect(swipe.error?.type, CatApiError.network);

      await swipe.retry();
      expect(swipe.error?.type, CatApiError.network);
      await swipe.retry();
      expect(swipe.current?.id, 'b');
      expect(swipe.likes, 1);
    });
  });

  group('BreedsController', () {
    test(
      'список грузится один раз, после ошибки вкладка пробует снова',
      () async {
        final server = ScriptedServer()
          ..reply({'message': 'bad key'}, status: 401)
          ..reply([
            {'id': 'abys', 'name': 'Abyssinian'},
          ]);
        final breeds = BreedsController(server.api());
        breeds.ensureLoaded();
        await waitForErrorScreen();
        expect(breeds.error?.type, CatApiError.auth);

        // Повторное открытие вкладки после ошибки пробует загрузить снова.
        breeds.ensureLoaded();
        await pumpEventQueue();
        expect(breeds.breeds.single.name, 'Abyssinian');
        expect(server.requests, hasLength(2));

        // Когда список есть, вкладка больше ничего не грузит.
        breeds.ensureLoaded();
        expect(server.requests, hasLength(2));
      },
    );
  });

  group('Эло', () {
    test('победа над сильным даёт больше, чем над слабым', () {
      final upset = eloDelta(winner: 1000, loser: 1200);
      final expected = eloDelta(winner: 1200, loser: 1000);
      expect(eloDelta(winner: 1000, loser: 1000), 16);
      expect(upset, greaterThan(16));
      expect(expected, lessThan(16));
      expect(upset + expected, closeTo(32, 0.0001));
    });
  });

  group('DuelController', () {
    test('выбор меняет рейтинг пары на одну величину', () async {
      final server = ScriptedServer()
        ..reply([for (var i = 0; i < 10; i++) catJson('d$i', breed: 'B$i')]);
      final store = MemoryStore();
      final duel = DuelController(server.api(), store, random: Random(1));
      await duel.ensureStarted();

      final (a, b) = duel.pair!;
      duel.choose(a);
      expect(a.rating, 1016);
      expect(b.rating, 984);
      expect(a.wins, 1);
      expect(duel.played, 1);
      final saved = jsonDecode(store.duel!) as List;
      expect(saved, hasLength(2));
    });

    test('каждый третий раунд возвращается кот и набирает подбор', () async {
      final server = ScriptedServer()
        ..reply([for (var i = 0; i < 10; i++) catJson('d$i')])
        ..reply([for (var i = 10; i < 20; i++) catJson('d$i')]);
      final duel = DuelController(
        server.api(),
        MemoryStore(),
        random: Random(2),
      );
      await duel.ensureStarted();

      final champion = duel.pair!.$1;
      duel.choose(champion);
      // Второй раунд: обе карточки новые.
      final second = duel.pair!;
      expect([second.$1.id, second.$2.id], isNot(contains(champion.id)));
      duel.choose(second.$1);
      // Третий раунд: вернулся самый сильный кот не из прошлой пары.
      final third = duel.pair!;
      expect([third.$1.id, third.$2.id], contains(champion.id));
      duel.choose(champion);
      expect(champion.wins, 2);
      expect(duel.takeMatch(), isNull);
    });

    test('кот подобран после трёх побед с высоким рейтингом', () async {
      final server = ScriptedServer()
        ..reply([for (var i = 0; i < 10; i++) catJson('m$i')])
        ..reply([for (var i = 10; i < 20; i++) catJson('m$i')])
        ..reply([for (var i = 20; i < 30; i++) catJson('m$i')]);
      final duel = DuelController(
        server.api(),
        MemoryStore(),
        random: Random(3),
      );
      await duel.ensureStarted();

      final champion = duel.pair!.$1;
      for (var round = 1; champion.wins < 3; round++) {
        final (a, b) = duel.pair!;
        final hasChampion = a.id == champion.id || b.id == champion.id;
        duel.choose(hasChampion ? champion : a);
        await pumpEventQueue();
        expect(round, lessThan(20));
      }
      expect(champion.rating, greaterThanOrEqualTo(DuelController.matchRating));
      expect(duel.takeMatch()?.id, champion.id);
      expect(duel.takeMatch(), isNull, reason: 'показываем один раз');
    });

    test(
      'рейтинги восстанавливаются, битые сохранения не ломают старт',
      () async {
        final server = ScriptedServer()
          ..reply([for (var i = 0; i < 10; i++) catJson('r$i')])
          ..reply([for (var i = 0; i < 10; i++) catJson('s$i')]);
        final store = MemoryStore();
        final first = DuelController(server.api(), store);
        await first.ensureStarted();
        first.choose(first.pair!.$1);

        final restored = DuelController(server.api(), store);
        await restored.ensureStarted();
        expect(restored.top.first.rating, 1016);

        final broken = DuelController(
          server.api(),
          MemoryStore()..duel = '{oops',
        );
        server.reply([catJson('x'), catJson('y')]);
        await broken.ensureStarted();
        expect(broken.pair, isNotNull);
        expect(broken.top, isEmpty);
      },
    );

    test('сброс обнуляет и пул, и пару на экране', () async {
      final server = ScriptedServer()
        ..reply([for (var i = 0; i < 10; i++) catJson('z$i')]);
      final store = MemoryStore();
      final duel = DuelController(server.api(), store, random: Random(4));
      await duel.ensureStarted();
      duel.choose(duel.pair!.$1);
      final (a, b) = duel.pair!;
      a.rating = 1100;

      duel.reset();
      expect(duel.top, isEmpty);
      expect(duel.played, 0);
      expect(a.rating, 1000);
      expect(b.games, 0);
      expect(store.duel, '[]');
    });

    test('повторное открытие вкладки после ошибки пробует снова', () async {
      final server = ScriptedServer()
        ..fail(const SocketException('offline'))
        ..reply([catJson('a'), catJson('b')]);
      final duel = DuelController(server.api(), MemoryStore());
      await duel.ensureStarted();
      expect(duel.error?.type, CatApiError.network);

      await duel.ensureStarted();
      expect(duel.pair, isNotNull);
    });

    test('ошибка сети не теряет рейтинг', () async {
      final server = ScriptedServer()
        ..reply([catJson('a'), catJson('b')])
        ..fail(const SocketException('offline'))
        ..reply([catJson('c'), catJson('d')]);
      final duel = DuelController(server.api(), MemoryStore());
      await duel.ensureStarted();
      duel.choose(duel.pair!.$1);
      await waitForErrorScreen();

      expect(duel.pair, isNull);
      expect(duel.error?.type, CatApiError.network);
      await duel.retry();
      expect(duel.pair, isNotNull);
      expect(duel.top.first.rating, 1016);
    });
  });
}

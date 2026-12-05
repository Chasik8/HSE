import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kototinder/models/rated_cat.dart';
import 'package:kototinder/state/breeds_controller.dart';
import 'package:kototinder/state/duel_controller.dart';
import 'package:kototinder/state/swipe_controller.dart';
import 'package:kototinder/ui/app.dart';

import 'fakes.dart';

/// В тестах сеть недоступна, поэтому фото всегда уходят в заглушку (A8).
Future<SwipeController> pumpApp(
  WidgetTester tester,
  ScriptedServer server, {
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = server.api();
  final store = MemoryStore();
  final swipe = SwipeController(api, store);
  await tester.pumpWidget(
    KototinderApp(
      swipe: swipe,
      duel: DuelController(api, store),
      breeds: BreedsController(api),
    ),
  );
  await tester.runAsync(swipe.start);
  await settle(tester);
  return swipe;
}

/// Фото в тестах грузятся бесконечно, поэтому крутим кадры с шагом, без pumpAndSettle.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Убираем дерево, чтобы бесконечные индикаторы загрузки не мешали завершению теста.
Future<void> finish(WidgetTester tester) => tester.pumpWidget(const SizedBox());

String breedOnCard(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('cat_breed_name'))).data!;

String counterText(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('like_counter')),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  final cats = [for (var i = 0; i < 6; i++) catJson('c$i', breed: 'Breed$i')];

  testWidgets('кнопки и свайп: один лайк на действие даже при двойном тапе', (
    tester,
  ) async {
    await pumpApp(tester, ScriptedServer()..reply(cats));
    expect(breedOnCard(tester), 'Breed0');

    final like = find.byKey(const ValueKey('like_button'));
    await tester.tap(like);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(like, warnIfMissed: false);
    await settle(tester);
    expect(counterText(tester), '1');
    expect(breedOnCard(tester), 'Breed1');

    await tester.tap(find.byKey(const ValueKey('dislike_button')));
    await settle(tester);
    expect(counterText(tester), '1');
    expect(breedOnCard(tester), 'Breed2');

    await tester.drag(
      find.byKey(const ValueKey('cat_card')),
      const Offset(300, 0),
    );
    await settle(tester);
    expect(counterText(tester), '2');
    expect(breedOnCard(tester), 'Breed3');

    await tester.drag(
      find.byKey(const ValueKey('cat_card')),
      const Offset(-300, 0),
    );
    await settle(tester);
    expect(counterText(tester), '2');
    expect(breedOnCard(tester), 'Breed4');

    // Короткий жест не считается действием, карточка возвращается.
    await tester.drag(
      find.byKey(const ValueKey('cat_card')),
      const Offset(30, 0),
    );
    await settle(tester);
    expect(breedOnCard(tester), 'Breed4');
    await finish(tester);
  });

  testWidgets('детали показывают того же кота, Back ничего не сбрасывает', (
    tester,
  ) async {
    final server = ScriptedServer()
      ..reply(cats)
      ..reply([
        {
          'id': 'breed1',
          'name': 'Breed1',
          'description': 'Breed1 description',
          'temperament': 'Calm',
          'height': {'metric': '25 - 30'},
        },
      ]);
    await pumpApp(tester, server);
    await tester.tap(find.byKey(const ValueKey('like_button')));
    await settle(tester);

    await tester.tap(find.byKey(const ValueKey('cat_card')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await settle(tester);
    expect(find.text('Breed1 description'), findsOneWidget);
    expect(find.text('Calm'), findsOneWidget);
    // Рост есть только в каталоге пород, значит детали дополнены оттуда.
    expect(find.text('25-30 см'), findsOneWidget);

    await tester.pageBack();
    await settle(tester);
    expect(breedOnCard(tester), 'Breed1');
    expect(counterText(tester), '1');
    await finish(tester);
  });

  testWidgets('ошибка при запуске: сообщение и повтор', (tester) async {
    final server = ScriptedServer()
      ..fail(const SocketException('offline'))
      ..reply(cats);
    await pumpApp(tester, server);
    expect(
      find.text('Нет подключения к интернету. Проверьте сеть.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('retry_button')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await settle(tester);
    expect(breedOnCard(tester), 'Breed0');
    await finish(tester);
  });

  testWidgets('вкладка пород и детали породы', (tester) async {
    final server = ScriptedServer()
      ..reply(cats)
      ..reply([
        {
          'id': 'sib',
          'name': 'Siberian',
          'origin': 'Russia',
          'description': 'Fluffy',
        },
      ]);
    await pumpApp(tester, server);

    await tester.tap(find.byKey(const ValueKey('breeds_tab')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await settle(tester);
    await tester.tap(find.text('Siberian'));
    await settle(tester);
    expect(find.text('Fluffy'), findsOneWidget);
    expect(find.text('Russia'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('кот без породы и узкий экран 320 dp', (tester) async {
    await pumpApp(
      tester,
      ScriptedServer()..reply([catJson('nobreed')]),
      size: const Size(320, 568),
    );
    expect(breedOnCard(tester), 'Порода неизвестна');
    // Ключ задан, но порода не пришла: подсказка про ключ на главном экране.
    expect(
      find.text('Сервер не прислал породы: проверьте ключ API.'),
      findsOneWidget,
    );
    // В тестах сети нет: фото не грузится, видна заглушка с повтором.
    expect(find.text('Фото не загрузилось'), findsWidgets);
    await tester.tap(find.text('Загрузить снова').first);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('альбомная ориентация: карточка не сплющивается', (tester) async {
    await pumpApp(
      tester,
      ScriptedServer()..reply(cats),
      size: const Size(800, 392),
    );
    final card = tester.getSize(find.byKey(const ValueKey('cat_card')));
    expect(card.height, greaterThan(150));
    expect(find.byKey(const ValueKey('like_button')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('like_button')));
    await settle(tester);
    expect(counterText(tester), '1');
    await finish(tester);
  });

  testWidgets('подбор кота не открывается поверх другой вкладки', (
    tester,
  ) async {
    final server = ScriptedServer()
      ..reply(cats)
      ..reply([for (var i = 0; i < 10; i++) catJson('d$i', breed: 'D$i')])
      ..reply([for (var i = 10; i < 20; i++) catJson('d$i', breed: 'D$i')]);
    final api = server.api();
    final duel = DuelController(api, MemoryStore());
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final swipe = SwipeController(api, MemoryStore());
    await tester.pumpWidget(
      KototinderApp(swipe: swipe, duel: duel, breeds: BreedsController(api)),
    );
    await tester.runAsync(swipe.start);
    await tester.tap(find.text('Дуэль'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await settle(tester);

    // Чемпион побеждает, пока до подбора не останется одна победа.
    final champion = duel.pair!.$1;
    for (var round = 0; round < 15; round++) {
      if (champion.wins == 2 && _has(duel, champion)) break;
      duel.choose(_has(duel, champion) ? champion : duel.pair!.$1);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    expect(champion.wins, 2);
    expect(_has(duel, champion), isTrue);
    await settle(tester);

    // Переходим на "Коты" и только потом засчитываем решающую победу.
    await tester.tap(find.text('Коты'));
    await settle(tester);
    duel.choose(champion);
    await settle(tester);
    expect(find.text('Ваш кот найден!'), findsNothing);

    await tester.tap(find.text('Дуэль'));
    await settle(tester);
    expect(find.text('Ваш кот найден!'), findsOneWidget);
    await finish(tester);
  });
}

bool _has(DuelController duel, RatedCat cat) {
  final pair = duel.pair;
  return pair != null && (pair.$1.id == cat.id || pair.$2.id == cat.id);
}

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kototinder/api/cat_api.dart';

import 'fakes.dart';

Matcher throwsApiError(CatApiError type) =>
    throwsA(isA<CatApiException>().having((e) => e.type, 'type', type));

void main() {
  test('кот приходит с породой, ключ и адрес берутся из настроек', () async {
    final server = ScriptedServer()..reply([catJson('a', breed: 'Abyssinian')]);
    final cats = await server.api().fetchCats();

    expect(cats.single.breed?.name, 'Abyssinian');
    expect(cats.single.aspectRatio, closeTo(4 / 3, 0.001));
    final url = server.requests.single;
    expect(url.toString(), startsWith('https://test.local/v1/images/search'));
    expect(url.queryParameters['has_breeds'], '1');
  });

  test('кот без породы не ломает разбор', () async {
    final server = ScriptedServer()..reply([catJson('a')]);
    final cats = await server.api().fetchCats();
    expect(cats.single.breed, isNull);
  });

  test('битая порода не выкидывает кота, пустое имя не принимается', () async {
    final server = ScriptedServer()
      ..reply([
        {
          'id': 'a',
          'url': 'https://example.com/a.jpg',
          'breeds': [
            {'id': 'x', 'name': ''},
          ],
        },
      ]);
    final cats = await server.api().fetchCats();
    expect(cats.single.breed, isNull);
  });

  test('битые элементы пропускаются, целые остаются', () async {
    final server = ScriptedServer()
      ..reply([
        {'id': 1},
        catJson('ok'),
      ]);
    final cats = await server.api().fetchCats();
    expect(cats.single.id, 'ok');
  });

  test('ключ уходит в заголовке x-api-key', () async {
    late http.Request seen;
    final api = CatApi(
      client: MockClient((request) async {
        seen = request;
        return http.Response('[]', 200);
      }),
      baseUrl: 'https://test.local/v1/',
      apiKey: 'secret',
    );
    await expectLater(api.fetchBreeds(), throwsApiError(CatApiError.empty));
    expect(seen.headers['x-api-key'], 'secret');
    expect(seen.url.toString(), 'https://test.local/v1/breeds');
  });

  group('ошибки превращаются в понятные типы', () {
    test('нет сети', () async {
      final server = ScriptedServer()..fail(const SocketException('offline'));
      await expectLater(
        server.api().fetchCats(),
        throwsApiError(CatApiError.network),
      );
    });

    test('ошибка TLS тоже считается сетевой', () async {
      final server = ScriptedServer()
        ..fail(const HandshakeException('bad certificate'));
      await expectLater(
        server.api().fetchCats(),
        throwsApiError(CatApiError.network),
      );
    });

    test('неверный адрес API даёт понятную ошибку', () async {
      for (final base in ['localhost:8080/v1', 'ftp://test.local/v1', '::']) {
        final api = CatApi(
          client: MockClient((_) async => http.Response('[]', 200)),
          baseUrl: base,
          apiKey: '',
        );
        await expectLater(api.fetchCats(), throwsApiError(CatApiError.badUrl));
      }
    });

    test('медленный ответ упирается в таймаут', () async {
      final api = CatApi(
        client: MockClient((_) => Completer<http.Response>().future),
        baseUrl: 'https://test.local/v1',
        apiKey: '',
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(api.fetchCats(), throwsApiError(CatApiError.timeout));
    });

    test('неверный ключ', () async {
      final server = ScriptedServer()..reply({'message': 'no'}, status: 403);
      await expectLater(
        server.api().fetchBreeds(),
        throwsApiError(CatApiError.auth),
      );
    });

    test('ошибка сервера с кодом', () async {
      final server = ScriptedServer()..reply({}, status: 503);
      await expectLater(
        server.api().fetchCats(),
        throwsA(
          isA<CatApiException>()
              .having((e) => e.type, 'type', CatApiError.server)
              .having((e) => e.message, 'message', contains('503')),
        ),
      );
    });

    test('пустой ответ', () async {
      final server = ScriptedServer()..reply([]);
      await expectLater(
        server.api().fetchCats(),
        throwsApiError(CatApiError.empty),
      );
    });

    test('битый JSON и неверная форма', () async {
      final server = ScriptedServer()
        ..raw('[{"id":')
        ..reply({'id': 'a'});
      final api = server.api();
      await expectLater(api.fetchCats(), throwsApiError(CatApiError.badData));
      await expectLater(api.fetchCats(), throwsApiError(CatApiError.badData));
    });
  });
}

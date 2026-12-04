import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kototinder/api/cat_api.dart';
import 'package:kototinder/storage/app_store.dart';

Map<String, Object?> catJson(String id, {String? breed}) => {
  'id': id,
  'url': 'https://example.com/$id.jpg',
  'width': 400,
  'height': 300,
  'breeds': [
    if (breed != null)
      {
        'id': breed.toLowerCase(),
        'name': breed,
        'origin': 'Egypt',
        'description': '$breed description',
        'temperament': 'Calm',
        'life_span': '12 - 15',
        'weight': {'metric': '3 - 5'},
        'energy_level': 4,
        'affection_level': 5,
        'intelligence': 3,
        'child_friendly': 2,
      },
  ],
};

/// Сервер, который отдаёт ответы по очереди. Функция в очереди может бросить ошибку.
class ScriptedServer {
  final List<Object> _responses = [];
  final List<Uri> requests = [];

  void reply(Object? json, {int status = 200}) =>
      _responses.add(http.Response(jsonEncode(json), status));

  void raw(String body, {int status = 200}) =>
      _responses.add(http.Response(body, status));

  void fail(Exception error) => _responses.add(error);

  CatApi api({Duration timeout = const Duration(seconds: 1)}) => CatApi(
    client: MockClient((request) async {
      requests.add(request.url);
      if (_responses.isEmpty) throw const SocketException('no script');
      final next = _responses.removeAt(0);
      if (next is Exception) throw next;
      return next as http.Response;
    }),
    baseUrl: 'https://test.local/v1',
    apiKey: 'test-key',
    timeout: timeout,
  );
}

class MemoryStore implements AppStore {
  int likes = 0;
  String? duel;

  @override
  Future<int> readLikes() async => likes;

  @override
  Future<void> writeLikes(int value) async => likes = value;

  @override
  Future<String?> readDuel() async => duel;

  @override
  Future<void> writeDuel(String json) async => duel = json;
}

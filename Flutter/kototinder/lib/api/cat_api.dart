import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/breed.dart';
import '../models/cat.dart';

enum CatApiError { network, timeout, auth, server, badData, empty, badUrl }

class CatApiException implements Exception {
  const CatApiException(this.type, {this.statusCode});

  final CatApiError type;
  final int? statusCode;

  String get message => switch (type) {
    CatApiError.network => 'Нет подключения к интернету. Проверьте сеть.',
    CatApiError.timeout => 'Сервер долго не отвечает. Попробуйте ещё раз.',
    CatApiError.auth => 'Нет доступа к TheCatAPI. Проверьте ключ API.',
    CatApiError.server =>
      'Сервер ответил ошибкой $statusCode. Попробуйте позже.',
    CatApiError.badData => 'Сервер прислал непонятные данные.',
    CatApiError.empty => 'Сервер ничего не прислал. Попробуйте ещё раз.',
    CatApiError.badUrl => 'Неверный адрес API. Проверьте CAT_API_BASE_URL.',
  };

  @override
  String toString() => 'CatApiException($type, $statusCode)';
}

class CatApi {
  CatApi({
    required this.client,
    required String baseUrl,
    required this.apiKey,
    this.timeout = const Duration(seconds: 10),
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl;

  final http.Client client;
  final String _baseUrl;
  final String apiKey;
  final Duration timeout;

  Future<List<Cat>> fetchCats({int limit = 10}) async {
    final json = await _getList('/images/search', {
      'has_breeds': '1',
      'limit': '$limit',
    });
    return _parse(json, Cat.fromJson);
  }

  Future<List<Breed>> fetchBreeds() async {
    final json = await _getList('/breeds', const {});
    return _parse(json, Breed.fromJson);
  }

  Future<List<Object?>> _getList(String path, Map<String, String> query) async {
    final uri = Uri.tryParse(
      '$_baseUrl$path',
    )?.replace(queryParameters: query.isEmpty ? null : query);
    // Адрес приходит из --dart-define, поэтому опечатка в нём тоже ошибка для пользователя.
    if (uri == null ||
        !(uri.isScheme('https') || uri.isScheme('http')) ||
        uri.host.isEmpty) {
      throw const CatApiException(CatApiError.badUrl);
    }
    final http.Response response;
    try {
      response = await client
          .get(uri, headers: {if (apiKey.isNotEmpty) 'x-api-key': apiKey})
          .timeout(timeout);
    } on TimeoutException {
      throw const CatApiException(CatApiError.timeout);
    } on IOException {
      // Сокеты, TLS (самоподписанный сертификат, прокси) и HTTP-ошибки dart:io.
      throw const CatApiException(CatApiError.network);
    } on http.ClientException {
      throw const CatApiException(CatApiError.network);
    }

    final status = response.statusCode;
    if (status == 401 || status == 403) {
      throw CatApiException(CatApiError.auth, statusCode: status);
    }
    if (status < 200 || status >= 300) {
      throw CatApiException(CatApiError.server, statusCode: status);
    }

    final Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const CatApiException(CatApiError.badData);
    }
    if (body is! List) throw const CatApiException(CatApiError.badData);
    if (body.isEmpty) throw const CatApiException(CatApiError.empty);
    return body;
  }

  /// Битые элементы пропускаются, если не осталось ни одного, это ошибка данных.
  List<T> _parse<T>(
    List<Object?> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final items = <T>[];
    for (final item in json) {
      if (item is! Map<String, dynamic>) continue;
      try {
        items.add(fromJson(item));
      } on FormatException {
        continue;
      }
    }
    if (items.isEmpty) throw const CatApiException(CatApiError.badData);
    return items;
  }
}

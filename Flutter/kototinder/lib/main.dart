import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'api/cat_api.dart';
import 'state/breeds_controller.dart';
import 'state/duel_controller.dart';
import 'state/swipe_controller.dart';
import 'storage/app_store.dart';
import 'ui/app.dart';

const _apiKey = String.fromEnvironment('CAT_API_KEY');
const _baseUrl = String.fromEnvironment(
  'CAT_API_BASE_URL',
  defaultValue: 'https://api.thecatapi.com/v1',
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = CatApi(client: http.Client(), baseUrl: _baseUrl, apiKey: _apiKey);
  final store = PrefsStore();
  runApp(
    KototinderApp(
      swipe: SwipeController(api, store)..start(),
      duel: DuelController(api, store),
      breeds: BreedsController(api),
    ),
  );
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'order_after.dart';
import 'order_before.dart';

/// Версия экрана: в вебе — параметр адреса `?v=before` или `?v=after`,
/// в APK — при сборке: `--dart-define=V=before` (см. README).
/// По умолчанию открывается исправленный экран.
const _builtVersion = String.fromEnvironment('V', defaultValue: 'after');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Во Flutter Web дерево доступности строится только по запросу.
  // Включаем его сразу, чтобы диктор видел экран без лишнего шага.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final before = kIsWeb
      ? Uri.base.queryParameters['v'] == 'before'
      : _builtVersion == 'before';
  runApp(CoffeeApp(before: before));
}

/// Тема приложения; тесты используют её же.
ThemeData appTheme() => ThemeData(
  colorSchemeSeed: const Color(0xFF6D4C41),
  useMaterial3: true,
  // На десктопе и в вебе Flutter по умолчанию делает элементы
  // компактными (кнопки 40 px). Возвращаем стандартные 48 px.
  visualDensity: VisualDensity.standard,
  materialTapTargetSize: MaterialTapTargetSize.padded,
);

class CoffeeApp extends StatelessWidget {
  const CoffeeApp({super.key, required this.before});

  final bool before;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: before ? 'Заказ: до правки' : 'Заказ: после правки',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: before ? const OrderBefore() : const OrderAfter(),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'order_after.dart';
import 'order_before.dart';

/// Версия экрана выбирается параметром адреса: `?v=before` или `?v=after`.
/// По умолчанию открывается исправленный экран.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Во Flutter Web дерево доступности строится только по запросу.
  // Включаем его сразу, чтобы диктор видел экран без лишнего шага.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final before = Uri.base.queryParameters['v'] == 'before';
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

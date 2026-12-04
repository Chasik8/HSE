import 'package:a11y_demo/order_after.dart';
import 'package:a11y_demo/order_before.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Экран в «телефоне» 360×740 с заданным масштабом шрифта.
Future<void> pumpScreen(WidgetTester tester, Widget screen,
    {double textScale = 1}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(colorSchemeSeed: const Color(0xFF6D4C41)),
    home: MediaQuery(
      data: MediaQueryData(
          size: const Size(360, 740),
          textScaler: TextScaler.linear(textScale)),
      child: screen,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('После правки', () {
    testWidgets('у всех нажимаемых элементов есть подпись', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderAfter());
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('нажимаемые области не меньше 48×48', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderAfter());
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('контраст текста не ниже 4.5:1', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderAfter());
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('кнопки читаются диктором как кнопки с названием',
        (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderAfter());
      expect(
        tester.getSemantics(find.byTooltip('Добавить порцию')),
        matchesSemantics(
          tooltip: 'Добавить порцию',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(find.bySemanticsLabel('Количество: 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Добавить порцию'));
      await tester.pump();
      expect(find.bySemanticsLabel('Количество: 2'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('при тексте 200 % всё помещается и доступно прокруткой',
        (tester) async {
      await pumpScreen(tester, const OrderAfter(), textScale: 2);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Оформить заказ'), 100,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Оформить заказ').hitTestable(), findsOneWidget);
    });
  });

  group('До правки', () {
    testWidgets('кнопки-иконки без подписей', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderBefore());
      final result = await labeledTapTargetGuideline.evaluate(tester);
      expect(result.passed, isFalse);
      handle.dispose();
    });

    testWidgets('нажимаемые области меньше 48×48', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderBefore());
      final result = await androidTapTargetGuideline.evaluate(tester);
      expect(result.passed, isFalse);
      handle.dispose();
    });

    testWidgets('контраст подсказки и описания ниже 4.5:1', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderBefore());
      final result = await textContrastGuideline.evaluate(tester);
      expect(result.passed, isFalse);
      handle.dispose();
    });

    testWidgets('при тексте 200 % вёрстка переполняется', (tester) async {
      await pumpScreen(tester, const OrderBefore(), textScale: 2);
      // Flutter сообщает о каждом переполнении (RenderFlex overflowed).
      expect(tester.takeException(), isNotNull);
    });
  });
}

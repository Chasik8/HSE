import 'package:a11y_demo/main.dart';
import 'package:a11y_demo/order_after.dart';
import 'package:a11y_demo/order_before.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Экран в «телефоне» [size] (по умолчанию 360×740) с заданным масштабом шрифта.
/// [supportsAnnounce]: true — как в вебе и на iOS, false — как на Android.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
  bool supportsAnnounce = true,
  Size size = const Size(360, 740),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme(), // та же тема, что в приложении (кнопки 48 px в вебе)
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          supportsAnnounce: supportsAnnounce,
        ),
        child: screen,
      ),
    ),
  );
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

    testWidgets('контраст текста не ниже 4,5:1', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderAfter());
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('кнопки читаются диктором как кнопки с названием', (
      tester,
    ) async {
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

    testWidgets('результат действий объявляется диктору словами', (
      tester,
    ) async {
      final spoken = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            final data = (message as Map?)?['data'];
            if (data is Map && data['message'] != null) {
              spoken.add('${data['message']}');
            }
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      await pumpScreen(tester, const OrderAfter());
      await tester.tap(find.byTooltip('Добавить порцию'));
      await tester.pump();
      await tester.tap(find.text('Оформить заказ'));
      await tester.pump();
      await tester.tap(find.text('Заказ оформлен'));
      await tester.pump();
      expect(spoken, [
        'Количество: 2, итого 640 ₽',
        'Заказ оформлен: Капучино, 2 шт., 640 ₽',
        'Заказ уже оформлен',
      ]);
      await tester.pumpAndSettle(const Duration(seconds: 5)); // SnackBar
    });

    testWidgets('без объявлений (Android) итог — liveRegion, заказ — SnackBar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final spoken = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            if ((message as Map?)?['type'] == 'announce') spoken.add(message);
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      await pumpScreen(tester, const OrderAfter(), supportsAnnounce: false);
      expect(
        tester.getSemantics(find.text('Итого')),
        isSemantics(isLiveRegion: true),
      );
      await tester.tap(find.byTooltip('Добавить порцию'));
      await tester.pump();
      // Оформление и повторное нажатие читаются через SnackBar (он liveRegion).
      await tester.tap(find.text('Оформить заказ'));
      await tester.pumpAndSettle();
      expect(
        find.text('Заказ оформлен: Капучино, 2 шт., 640 ₽'),
        findsOneWidget,
      );
      await tester.tap(find.text('Заказ оформлен'));
      await tester.pumpAndSettle();
      expect(find.text('Заказ уже оформлен'), findsOneWidget);
      // Новое количество — старое сообщение о заказе убирается.
      await tester.tap(find.byTooltip('Добавить порцию'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(spoken, isEmpty);
      handle.dispose();
    });

    testWidgets('у поля промокода есть название и подсказка формата', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderAfter());
      expect(
        tester.getSemantics(find.byType(EditableText)),
        isSemantics(
          isTextField: true,
          label: 'Промокод',
          hint: 'Необязательно. Формат: 4 буквы, дефис, 4 цифры',
        ),
      );
      handle.dispose();
    });

    for (final size in const [Size(360, 740), Size(360, 640)]) {
      testWidgets('при тексте 200 % всё помещается и доступно прокруткой '
          '(${size.width.toInt()}×${size.height.toInt()})', (tester) async {
        await pumpScreen(tester, const OrderAfter(), textScale: 2, size: size);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('Оформить заказ'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Оформить заказ').hitTestable(), findsOneWidget);
      });
    }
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

    testWidgets('контраст подсказки и описания ниже 4,5:1', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, const OrderBefore());
      final result = await textContrastGuideline.evaluate(tester);
      expect(result.passed, isFalse);
      handle.dispose();
    });

    testWidgets('при тексте 200 % вёрстка переполняется', (tester) async {
      // Flutter сообщает о каждом переполнении (RenderFlex overflowed).
      // Собираем сообщения сами, чтобы они не засоряли вывод тестов.
      final overflows = <String>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) =>
          overflows.add(details.exceptionAsString());
      await pumpScreen(tester, const OrderBefore(), textScale: 2);
      FlutterError.onError = previous;
      expect(overflows, isNotEmpty);
      expect(overflows.first, contains('overflowed'));
    });
  });
}

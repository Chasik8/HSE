# Доступность (Accessibility) во Flutter: демо

Доклад НИС Flutter, 5 декабря 2026. Часовских Никита.

* Слайды: [submission/slides.pdf](submission/slides.pdf) и [submission/slides.pptx](submission/slides.pptx) (в PPTX — видео на слайде 07 и заметки докладчика)
* Текст выступления и ответы на вопросы: [SPEECH.md](SPEECH.md)
* Видео «до и после» со звуком диктора: [submission/screen_reader_before_after.mp4](submission/screen_reader_before_after.mp4)
  (голос диктора переозвучен Vosk по журналу Orca; оригинал с голосом Orca — [screen_reader_before_after_orca.mp4](submission/screen_reader_before_after_orca.mp4))
* Скриншот с увеличенным текстом: [submission/after_text200.png](submission/after_text200.png)
* Все результаты: [submission/README.md](submission/README.md)
* APK для Android, две версии ставятся рядом: [релиз a11y-demo-v1.1.0](https://github.com/Chasik8/HSE/releases/tag/a11y-demo-v1.1.0) —
  `a11y-demo-before.apk` («Кофейня: до правки») и `a11y-demo-after.apk` («Кофейня: после правки»)

Один экран, «Ваш заказ» в кофейне, в двух версиях:

* `?v=before` — экран до правки, с типичными ошибками доступности;
* `?v=after` (по умолчанию) — тот же экран после правки.

На Android это два отдельных приложения (flavor `before` и `after`), версия задаётся при сборке.

Код: `lib/order_before.dart` и `lib/order_after.dart`. Проверки: `test/accessibility_test.dart`.

## Запуск

Нужен Flutter 3.44 или новее (`pubspec.yaml`: Dart ≥ 3.12); проверено на Flutter 3.44.0. На более старых версиях не проверялось.

```sh
flutter pub get
flutter run -d chrome                # откроется исправленный экран
# экран до правки: добавьте ?v=before к адресу в браузере
flutter test                         # 13 проверок доступности

# APK (нужна JDK 17): два приложения, ставятся рядом
flutter build apk --release --flavor before --dart-define=V=before
flutter build apk --release --flavor after  --dart-define=V=after
# → build/app/outputs/flutter-apk/app-before-release.apk, app-after-release.apk
```

На телефоне: Настройки → Спец. возможности → TalkBack, открыть «Кофейня: до правки» и
«Кофейня: после правки» и пройти экран свайпами вправо. Крупный шрифт — Настройки → Экран →
Размер текста.

## Проверка

1. **Сценарий с диктором.** Включите диктор (Windows: NVDA или «Экранный диктор» Ctrl+Win+Enter,
   macOS: VoiceOver Cmd+F5, Linux: Orca, Android: TalkBack) и откройте приложение в Chrome.
   Дойдите до кнопки «+» и нажмите её, затем оформите заказ.
   * `?v=before`: кнопки озвучиваются просто «кнопка», результат не объявляется; на ПК Enter
     до них не доходит (проверено в Orca и Chromium), на телефоне двойной тап сработает, но кнопка без названия.
   * `?v=after`: «Добавить порцию, кнопка» → «Количество: 2, итого 640 ₽» → «Заказ оформлен: Капучино, 2 шт., 640 ₽».
     На Android объявлений нет (платформа их не рекомендует): TalkBack читает новую сумму через `liveRegion`
     у строки «Итого», а оформление — через SnackBar.
2. **Увеличенный текст.** В Chrome откройте `chrome://settings/fonts`, поставьте размер шрифта 32
   (обычный — 16, то есть 200 %; пресет «Очень крупный» даёт только 24 = 150 %) и перезагрузите страницу.
   В `?v=before` описание вылезает из карточки и цена обрезана, `?v=after` помещается и прокручивается.
3. **Автотесты.** `flutter test` — 13 проверок: подписи, цели 48×48, контраст, объявления голосом, liveRegion без объявлений, подсказка у поля, текст 200 % на 360×740 и 360×640.

Flutter Web берёт масштаб текста из размера шрифта браузера. На телефоне используйте
системную настройку размера шрифта.

## Что исправлено

| Было (`order_before.dart`) | Стало (`order_after.dart`) |
|---|---|
| Иконки `+`, `−` и сердечко — `GestureDetector` без подписи. Диктор говорит «кнопка», клавиатура до них не доходит | `IconButton` с `tooltip`: подпись для диктора, фокус и нажатие с клавиатуры |
| «Оформить» — контейнер с жестом, после нажатия только зелёный цвет и галочка | `FilledButton`, результат объявляется через `SemanticsService.sendAnnouncement` (если платформа поддерживает, см. `MediaQuery.supportsAnnounceOf`) и показывается в `SnackBar`; повторное нажатие отвечает «Заказ уже оформлен» |
| Изменение количества никак не озвучивается | Объявление «Количество: 2, итого 640 ₽»; без объявлений (Android) — `liveRegion` у строки «Итого» |
| Поле промокода без названия, только бледная подсказка `XXXX-0000` | `labelText: 'Промокод'`, формат — подсказка самого поля (`Semantics(hint:)`, в вебе `aria-description`): диктор читает её вместе с названием |
| Бледный текст: описание `#BDBDBD` на карточке (1,7:1), подсказка `#DDDDDD` на белом (1,4:1), белая надпись «Оформить» на `#BCAAA4` (2,2:1) | Цвета темы, контраст не ниже 4,5:1 |
| Цели нажатия 20–22 px | 48×48 px, `VisualDensity.standard` (в вебе и на ПК Flutter по умолчанию компактный) |
| Фиксированные высоты, нет прокрутки: при 200 % текст налезает и обрезается | Без фиксированных высот, `SingleChildScrollView`, `Wrap` |
| Картинка без описания | `ExcludeSemantics` (декоративная), название, описание и цена читаются одной фразой через `MergeSemantics` |

Общее для обеих версий (`main.dart`): язык интерфейса — русский (`locale: Locale('ru')`, `flutter_localizations`).
Без этого Flutter Web ставит `<html lang="en-US">`, и диктор может читать русский текст английским голосом.

Результаты лежат в [submission/](submission/README.md).

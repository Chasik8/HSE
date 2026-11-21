# Результат

Web версия в браузере на ПК (Chromium), сборка `flutter build web`, окно 1280 на 720. Данные лежат в `localStorage` под ключом `practice.todos`.

## Видео

Пустой список, добавление трёх задач (две с одинаковым названием), перезагрузка страницы и восстановление, отмена и подтверждение удаления, перезагрузка после удаления, ошибка чтения и "Повторить", сбой записи.

![demo](demo.gif)

Тот же ролик в mp4: [demo.mp4](demo.mp4)

Ошибка чтения получена записью сломанного JSON `[{"id":7` в `localStorage`. Сбой записи получен подменой `localStorage.setItem`, которая бросает `QuotaExceededError`.

## Скриншоты

Первый запуск

![empty](empty.png)

Задачи добавлены

![list](list.png)

После перезагрузки страницы

![reload](after_reload.png)

Подтверждение удаления

![dialog](delete_dialog.png)

После удаления

![after](after_delete.png)

После удаления и перезагрузки

![after reload](after_delete_reload.png)

Ошибка чтения, добавление заблокировано

![read error](read_error.png)

После исправления данных и "Повторить"

![retry](after_retry.png)

Сбой записи, список прежний

![save error](save_error.png)

## Проверки

Полный вывод в [checks.txt](checks.txt).

```
flutter analyze
No issues found!

flutter test
All tests passed! (1)

flutter test test/student_checks.dart test/behavior_check.dart
All tests passed! (21)
```

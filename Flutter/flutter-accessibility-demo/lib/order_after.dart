import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'order_model.dart';

const _promoHint = 'Необязательно. Формат: 4 буквы, дефис, 4 цифры';

/// Тот же экран ПОСЛЕ правки.
class OrderAfter extends StatefulWidget {
  const OrderAfter({super.key});

  @override
  State<OrderAfter> createState() => _OrderAfterState();
}

class _OrderAfterState extends State<OrderAfter> {
  int count = 1;
  bool favorite = false;
  bool done = false;

  /// Сообщает диктору о результате действия, которое не двигает фокус.
  /// Где платформа не поддерживает объявления (Android их не рекомендует),
  /// итог читает liveRegion у строки «Итого», а оформление — SnackBar.
  void _announce(String message) {
    if (!MediaQuery.supportsAnnounceOf(context)) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  void _setCount(int value) {
    setState(() {
      count = value;
      done = false; // новый состав заказа — оформить заново
    });
    // Сообщение о прошлом заказе со старой суммой больше не актуально.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _announce('Количество: $count, итого ${rub(unitPrice * count)}');
  }

  void _submit() {
    if (done) {
      // Повторное нажатие не создаёт второй заказ, но и не молчит:
      // объявление, а где объявлений нет (Android) — SnackBar (liveRegion).
      if (MediaQuery.supportsAnnounceOf(context)) {
        _announce('Заказ уже оформлен');
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Заказ уже оформлен')));
      }
      return;
    }
    setState(() => done = true);
    final message =
        'Заказ оформлен: $productName, $count шт., '
        '${rub(unitPrice * count)}';
    _announce(message);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ваш заказ')),
      // Прокрутка и отсутствие фиксированных высот: при крупном шрифте
      // экран растёт вниз, а не обрезается.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Картинка декоративная: название товара есть рядом текстом.
                    ExcludeSemantics(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.local_cafe,
                          size: 40,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      // Название, описание и цена читаются одной фразой.
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(productName, style: text.titleMedium),
                            Text(
                              productDetails,
                              style: text.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              '${rub(unitPrice)} за порцию',
                              style: text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      // Состояние передаёт подпись: она говорит, что случится
                      // при нажатии («Добавить…» или «Убрать…»).
                      tooltip: favorite
                          ? 'Убрать из избранного'
                          : 'Добавить в избранное',
                      icon: Icon(
                        favorite ? Icons.favorite : Icons.favorite_border,
                      ),
                      color: scheme.error,
                      onPressed: () => setState(() => favorite = !favorite),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                IconButton.outlined(
                  tooltip: 'Убрать одну порцию',
                  icon: const Icon(Icons.remove),
                  onPressed: count > 1 ? () => _setCount(count - 1) : null,
                ),
                Semantics(
                  label: 'Количество: $count',
                  excludeSemantics: true,
                  child: Text('$count', style: text.titleLarge),
                ),
                IconButton.outlined(
                  tooltip: 'Добавить порцию',
                  icon: const Icon(Icons.add),
                  onPressed: () => _setCount(count + 1),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Подсказка формата — часть самого поля: диктор прочитает её
            // вместе с названием, а не отдельной строкой рядом.
            Semantics(
              hint: _promoHint,
              child: const TextField(
                decoration: InputDecoration(
                  labelText: 'Промокод',
                  helper: ExcludeSemantics(child: Text(_promoHint)),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 24),
            MergeSemantics(
              child: Semantics(
                // Без объявлений (Android) диктор сам прочитает новую сумму.
                liveRegion: !MediaQuery.supportsAnnounceOf(context),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text('Итого', style: text.titleMedium),
                    Text(
                      rub(unitPrice * count),
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _submit,
              icon: Icon(done ? Icons.check : Icons.shopping_bag_outlined),
              label: Text(done ? 'Заказ оформлен' : 'Оформить заказ'),
            ),
          ],
        ),
      ),
    );
  }
}

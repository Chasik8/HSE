import 'package:flutter/material.dart';

import 'order_model.dart';

/// Экран заказа ДО правки. Типичные ошибки собраны специально:
/// кнопки-иконки без подписей, жесты вместо кнопок, поле без названия,
/// бледный текст, фиксированные высоты и результат, показанный только цветом.
class OrderBefore extends StatefulWidget {
  const OrderBefore({super.key});

  @override
  State<OrderBefore> createState() => _OrderBeforeState();
}

class _OrderBeforeState extends State<OrderBefore> {
  int count = 1;
  bool favorite = false;
  bool done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ваш заказ',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              // Карточка товара фиксированной высоты.
              Container(
                height: 96,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F2EF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD7CCC8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.local_cafe,
                          size: 40, color: Color(0xFF6D4C41)),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(productName,
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w600)),
                          Text(productDetails,
                              style: TextStyle(
                                  fontSize: 13, color: Color(0xFFBDBDBD))),
                        ],
                      ),
                    ),
                    // Сердечко: только иконка и жест.
                    GestureDetector(
                      onTap: () => setState(() => favorite = !favorite),
                      child: Icon(
                        favorite ? Icons.favorite : Icons.favorite_border,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Количество: маленькие иконки без подписей.
              SizedBox(
                height: 32,
                child: Row(
                  children: [
                    Text(rub(unitPrice),
                        style: const TextStyle(fontSize: 16)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () =>
                          setState(() => count = count > 1 ? count - 1 : 1),
                      child: const Icon(Icons.remove_circle_outline, size: 22),
                    ),
                    SizedBox(
                      width: 32,
                      child: Text('$count',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16)),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => count++),
                      child: const Icon(Icons.add_circle_outline, size: 22),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Поле без названия: только бледная подсказка внутри.
              const SizedBox(
                height: 44,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'XXXX-0000',
                    hintStyle: TextStyle(color: Color(0xFFDDDDDD)),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  const Text('Итого', style: TextStyle(fontSize: 16)),
                  const Spacer(),
                  Text(rub(unitPrice * count),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              // «Кнопка» из контейнера и жеста: не фокусируется с клавиатуры.
              GestureDetector(
                onTap: () => setState(() => done = true),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? Colors.green : const Color(0xFFBCAAA4),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: done
                      ? const Icon(Icons.check, color: Colors.white)
                      : const Text('Оформить',
                          style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

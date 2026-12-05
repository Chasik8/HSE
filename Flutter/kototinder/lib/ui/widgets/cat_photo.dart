import 'dart:ui';

import 'package:flutter/material.dart';

/// Фото из сети целиком, без обрезки, поверх размытой копии самого себя.
/// До первого кадра непрозрачная заглушка, при ошибке кнопка повтора.
class CatPhoto extends StatefulWidget {
  const CatPhoto({super.key, required this.url});

  final String url;

  @override
  State<CatPhoto> createState() => _CatPhotoState();
}

class _CatPhotoState extends State<CatPhoto> {
  /// Новый ключ заставляет Image загрузить фото заново.
  int _attempt = 0;

  /// Один провайдер на фон и фото: картинка скачивается и декодируется один раз.
  late NetworkImage _image = NetworkImage(widget.url);

  @override
  void didUpdateWidget(CatPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _image = NetworkImage(widget.url);
  }

  void _retry() {
    _image.evict();
    setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Поля вокруг фото закрывает размытая копия той же картинки (тот же провайдер,
        // поэтому второй загрузки нет).
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Image(
            image: _image,
            key: ValueKey('background $_attempt'),
            fit: BoxFit.cover,
            color: Colors.black.withValues(alpha: 0.25),
            colorBlendMode: BlendMode.srcATop,
            // Фон декоративный: ошибку показывает основное фото поверх.
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        ),
        Image(
          image: _image,
          key: ValueKey(_attempt),
          fit: BoxFit.contain,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded || frame != null) return child;
            return ColoredBox(
              color: colors.surfaceContainerHighest,
              child: const Center(child: CircularProgressIndicator()),
            );
          },
          // Повтор отдельной кнопкой: тап по остальной карточке открывает детали.
          errorBuilder: (context, error, stackTrace) => ColoredBox(
            color: colors.surfaceContainerHighest,
            // На низкой карточке (узкий экран, альбомная ориентация) заглушка ужимается.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: colors.outline,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Фото не загрузилось',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  TextButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Загрузить снова'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

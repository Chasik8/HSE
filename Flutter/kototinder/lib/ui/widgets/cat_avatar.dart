import 'package:flutter/material.dart';

/// Круглое превью для списков. Фото декодируется маленьким, без него остаётся [fallback].
class CatAvatar extends StatelessWidget {
  const CatAvatar({super.key, required this.url, required this.fallback});

  final String? url;
  final Widget fallback;

  static const _size = 40.0;

  @override
  Widget build(BuildContext context) {
    final placeholder = CircleAvatar(
      radius: _size / 2,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: ExcludeSemantics(child: fallback),
    );
    final url = this.url;
    if (url == null) return placeholder;
    return ClipOval(
      child: SizedBox.square(
        dimension: _size,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: 120,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
              frame == null && !wasSynchronouslyLoaded ? placeholder : child,
          errorBuilder: (context, error, stackTrace) => placeholder,
        ),
      ),
    );
  }
}

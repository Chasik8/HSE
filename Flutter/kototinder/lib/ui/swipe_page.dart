import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/cat.dart';
import '../state/breeds_controller.dart';
import '../state/swipe_controller.dart';
import 'cat_details_page.dart';
import 'theme.dart';
import 'widgets/cat_photo.dart';
import 'widgets/status_views.dart';

class SwipePage extends StatefulWidget {
  const SwipePage({super.key, required this.controller, required this.catalog});

  final SwipeController controller;
  final BreedsController catalog;

  @override
  State<SwipePage> createState() => _SwipePageState();
}

class _SwipePageState extends State<SwipePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  Animation<Offset> _path = const AlwaysStoppedAnimation(Offset.zero);

  Offset _drag = Offset.zero;

  /// Пока карточка летит или возвращается, новые действия не принимаются.
  bool _busy = false;

  /// Ширина карточки нужна жестам, её читаем по ключу в момент действия.
  final _cardArea = GlobalKey();
  double get _width => _cardArea.currentContext?.size?.width ?? 360;

  SwipeController get _cats => widget.controller;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() => setState(() => _drag = _path.value));
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Future<void> _moveTo(Offset target) {
    _path = Tween(
      begin: _drag,
      end: target,
    ).animate(CurvedAnimation(parent: _motion, curve: Curves.easeOut));
    return _motion.forward(from: 0);
  }

  /// Общий путь для кнопок и жеста.
  Future<void> _decide({required bool like}) async {
    if (_busy || _cats.current == null) return;
    setState(() => _busy = true);
    HapticFeedback.lightImpact();
    await _moveTo(Offset((like ? 1.5 : -1.5) * _width, _drag.dy));
    if (!mounted) return;
    like ? _cats.like() : _cats.dislike();
    setState(() {
      _drag = Offset.zero;
      _busy = false;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_busy || _cats.current == null) return;
    setState(() => _drag += details.delta);
  }

  Future<void> _onPanEnd(DragEndDetails details) async {
    if (_busy || _cats.current == null) return;
    final speed = details.velocity.pixelsPerSecond.dx;
    final threshold = _width * 0.25;
    if (_drag.dx > threshold || speed > 900) return _decide(like: true);
    if (_drag.dx < -threshold || speed < -900) return _decide(like: false);
    setState(() => _busy = true);
    await _moveTo(Offset.zero);
    if (mounted) setState(() => _busy = false);
  }

  void _openDetails(Cat cat) {
    widget.catalog.ensureLoaded();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatDetailsPage(cat: cat, catalog: widget.catalog),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _cats,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Кототиндер'),
          actions: [
            LikeCounter(count: _cats.likes),
            const SizedBox(width: 16),
          ],
        ),
        body: SafeArea(child: _body()),
      ),
    );
  }

  Widget _body() {
    final current = _cats.current;
    if (current == null) {
      final error = _cats.error;
      return error == null
          ? const LoadingView(text: 'Ищем котика...')
          : ErrorView(error: error, onRetry: _cats.retry);
    }
    // В альбомной ориентации кнопки стоят справа от карточки, иначе она сплющивается.
    final landscape = isLandscape(context);
    return Column(
      children: [
        if (_cats.keyProblem case final problem?) _KeyHint(problem: problem),
        Expanded(
          child: Flex(
            direction: landscape ? Axis.horizontal : Axis.vertical,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: LayoutBuilder(
                    key: _cardArea,
                    builder: (context, constraints) =>
                        _cards(current, constraints.maxWidth),
                  ),
                ),
              ),
              Padding(
                padding: landscape
                    ? const EdgeInsets.only(right: 24)
                    : const EdgeInsets.only(top: 12, bottom: 20),
                child: Flex(
                  direction: landscape ? Axis.vertical : Axis.horizontal,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RoundButton(
                      id: 'dislike_button',
                      tooltip: 'Пропустить',
                      icon: Icons.close_rounded,
                      color: AppColors.nope,
                      onPressed: _busy ? null : () => _decide(like: false),
                    ),
                    const SizedBox(width: 40, height: 24),
                    _RoundButton(
                      id: 'like_button',
                      tooltip: 'Лайк',
                      icon: Icons.favorite_rounded,
                      color: AppColors.like,
                      onPressed: _busy ? null : () => _decide(like: true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cards(Cat current, double width) {
    final progress = (_drag.dx.abs() / (width * 0.25)).clamp(0.0, 1.0);
    final next = _cats.next;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Следующий кот под карточкой: его фото успевает загрузиться заранее.
        if (next != null)
          ExcludeSemantics(
            child: Transform.scale(
              scale: 0.92 + 0.08 * progress,
              child: _CatCard(key: ValueKey(next.id), cat: next),
            ),
          ),
        Transform.translate(
          offset: _drag,
          child: Transform.rotate(
            angle: _drag.dx / width * pi / 10,
            child: Semantics(
              identifier: 'cat_card',
              button: true,
              label: 'Открыть подробности',
              child: GestureDetector(
                onPanUpdate: _onPanUpdate,
                onPanEnd: _onPanEnd,
                onTap: _busy ? null : () => _openDetails(current),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _CatCard(
                      key: const ValueKey('cat_card'),
                      cat: current,
                      isCurrent: true,
                    ),
                    if (_drag.dx > 0)
                      _Stamp(
                        text: 'ЛАЙК',
                        color: AppColors.like,
                        opacity: progress,
                        alignment: Alignment.topLeft,
                      ),
                    if (_drag.dx < 0)
                      _Stamp(
                        text: 'НЕТ',
                        color: AppColors.nope,
                        opacity: progress,
                        alignment: Alignment.topRight,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class LikeCounter extends StatelessWidget {
  const LikeCounter({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'like_counter',
      label: 'Лайков: $count',
      excludeSemantics: true,
      child: Container(
        key: const ValueKey('like_counter'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.like.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.favorite_rounded, color: AppColors.like, size: 20),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Text(
                '$count',
                key: ValueKey(count),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.like,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatCard extends StatelessWidget {
  const _CatCard({super.key, required this.cat, this.isCurrent = false});

  final Cat cat;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final breed = cat.breed;
    final name = Text(
      breed?.name ?? unknownBreedLabel,
      key: isCurrent ? const ValueKey('cat_breed_name') : null,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w700,
      ),
    );
    final photo = CatPhoto(url: cat.imageUrl);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Непрозрачный фон: пока фото улетает в детали, следующая карточка не просвечивает.
            ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            isCurrent ? Hero(tag: cat.id, child: photo) : photo,
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000)],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      isCurrent
                          ? Semantics(identifier: 'cat_breed_name', child: name)
                          : name,
                      if (breed?.origin case final origin?)
                        Text(
                          origin,
                          style: const TextStyle(color: Colors.white70),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyHint extends StatelessWidget {
  const _KeyHint({required this.problem});

  final KeyProblem problem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.key_off_rounded,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(switch (problem) {
              KeyProblem.missing => 'Ключ API не задан: породы недоступны.',
              KeyProblem.rejected =>
                'Сервер не прислал породы: проверьте ключ API.',
            }, style: TextStyle(color: theme.colorScheme.onErrorContainer)),
          ),
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.text,
    required this.color,
    required this.opacity,
    required this.alignment,
  });

  final String text;
  final Color color;
  final double opacity;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Opacity(
          opacity: opacity,
          child: Transform.rotate(
            angle: alignment == Alignment.topLeft ? -0.25 : 0.25,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                border: Border.all(color: color, width: 4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: color,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.id,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String id;
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        identifier: id,
        child: IconButton.filled(
          key: ValueKey(id),
          tooltip: tooltip,
          onPressed: onPressed,
          iconSize: 34,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: color,
            disabledBackgroundColor: Colors.white,
            disabledForegroundColor: color.withValues(alpha: 0.4),
            fixedSize: const Size(72, 72),
            elevation: 4,
            shadowColor: const Color(0x55000000),
            side: BorderSide(color: color.withValues(alpha: 0.35), width: 2),
          ),
          icon: Icon(icon),
        ),
      ),
    );
  }
}

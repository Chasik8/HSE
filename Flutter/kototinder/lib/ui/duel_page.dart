import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/rated_cat.dart';
import '../state/duel_controller.dart';
import 'duel_rating_page.dart';
import 'match_page.dart';
import 'theme.dart';
import 'widgets/cat_photo.dart';
import 'widgets/status_views.dart';

class DuelPage extends StatefulWidget {
  const DuelPage({super.key, required this.controller, required this.active});

  final DuelController controller;

  /// Вкладка на экране. Подбор показывается только тогда, иначе ждёт возвращения.
  final bool active;

  @override
  State<DuelPage> createState() => _DuelPageState();
}

class _DuelPageState extends State<DuelPage> {
  /// Выбранный кот подсвечивается, пока не придёт следующая пара.
  String? _chosenId;

  DuelController get _duel => widget.controller;

  @override
  void initState() {
    super.initState();
    _duel.addListener(_showMatch);
  }

  @override
  void didUpdateWidget(DuelPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showMatch());
    }
  }

  @override
  void dispose() {
    _duel.removeListener(_showMatch);
    super.dispose();
  }

  void _showMatch() {
    if (!mounted || !widget.active) return;
    final match = _duel.takeMatch();
    if (match == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => MatchPage(cat: match),
      ),
    );
  }

  Future<void> _choose(RatedCat cat) async {
    if (_chosenId != null) return;
    HapticFeedback.selectionClick();
    setState(() => _chosenId = cat.id);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    _duel.choose(cat);
    setState(() => _chosenId = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Дуэль'),
        actions: [
          IconButton(
            tooltip: 'Рейтинг',
            icon: const Icon(Icons.leaderboard_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DuelRatingPage(controller: _duel),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _duel,
          builder: (context, _) => _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final pair = _duel.pair;
    if (pair == null) {
      final error = _duel.error;
      return error == null
          ? const LoadingView(text: 'Ищем соперников...')
          : ErrorView(error: error, onRetry: _duel.retry);
    }
    final theme = Theme.of(context);
    // В альбомной ориентации коты стоят рядом, а не друг над другом.
    final landscape = isLandscape(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          Text(
            'Кто милее? Нажмите на кота',
            style: theme.textTheme.titleMedium,
          ),
          Text(
            'Дуэлей сыграно: ${_duel.played}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Flex(
              direction: landscape ? Axis.horizontal : Axis.vertical,
              children: [
                Expanded(child: _contender(pair.$1)),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: theme.colorScheme.primary,
                    child: Text(
                      'VS',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Expanded(child: _contender(pair.$2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contender(RatedCat cat) {
    final colors = Theme.of(context).colorScheme;
    final chosen = _chosenId == cat.id;
    final faded = _chosenId != null && !chosen;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: faded ? 0.35 : 1,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: chosen ? 1.03 : 1,
        child: Material(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: chosen ? colors.primary : Colors.transparent,
              width: 4,
            ),
          ),
          child: InkWell(
            onTap: () => _choose(cat),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CatPhoto(url: cat.imageUrl),
                Positioned(
                  left: 12,
                  bottom: 12,
                  right: 12,
                  child: Row(
                    children: [
                      Flexible(
                        child: _Label(text: cat.breedName ?? unknownBreedLabel),
                      ),
                      if (cat.games > 0) ...[
                        const SizedBox(width: 8),
                        _Label(text: '${cat.rating.round()}'),
                      ],
                    ],
                  ),
                ),
                if (chosen)
                  Center(
                    child: Icon(
                      Icons.favorite_rounded,
                      size: 72,
                      color: colors.primary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

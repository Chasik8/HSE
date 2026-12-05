import 'package:flutter/material.dart';

import '../../api/cat_api.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final CatApiException error;
  final VoidCallback onRetry;

  IconData get _icon => switch (error.type) {
    CatApiError.network => Icons.wifi_off_rounded,
    CatApiError.timeout => Icons.hourglass_bottom_rounded,
    CatApiError.auth => Icons.key_off_rounded,
    CatApiError.badUrl => Icons.link_off_rounded,
    CatApiError.server ||
    CatApiError.badData ||
    CatApiError.empty => Icons.cloud_off_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              error.message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            MergeSemantics(
              child: Semantics(
                identifier: 'retry_button',
                child: FilledButton.icon(
                  key: const ValueKey('retry_button'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

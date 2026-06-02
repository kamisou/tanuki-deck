import 'package:flutter/material.dart';

/// A centered "something went wrong" panel with a retry action, shown when a
/// remote resource (catalogue, progress, subscription, …) fails to load. Keeps
/// error UX consistent across screens — pair it with `ref.invalidate(...)` to
/// re-run the failed provider.
class ErrorRetryView extends StatelessWidget {
  const ErrorRetryView({
    super.key,
    required this.onRetry,
    this.message = "Something went wrong. Please check your connection and "
        'try again.',
  });

  /// Called when the learner taps "Try again".
  final VoidCallback onRetry;

  /// Human-readable description of what failed.
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded,
                size: 56, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

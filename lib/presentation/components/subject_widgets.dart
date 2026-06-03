import 'package:flutter/material.dart';

import '../../core/srs/srs_stage.dart';
import '../../core/theme/app_theme.dart';
import '../../features/subjects/domain/subject.dart';

String subjectLabel(SubjectType type) =>
    type == SubjectType.kanji ? 'Kanji' : 'Vocabulary';

/// A compact square tile showing a subject's character on the Levels grid,
/// tinted by its spaced-repetition stage. Three states:
///  - **learned** ([category] set): coloured border + matching corner dot;
///  - **available** ([category] null, not [locked]): quiet neutral outline;
///  - **locked**: a padlock placeholder (prerequisites unmet / level gated).
class SubjectTile extends StatelessWidget {
  const SubjectTile({
    super.key,
    required this.subject,
    this.category,
    this.locked = false,
    this.onTap,
  });

  final Subject subject;
  final SrsCategory? category;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = category == null ? null : srsCategoryColor(category!);

    if (locked) {
      return _frame(
        scheme: scheme,
        borderColor: scheme.outlineVariant,
        fill: scheme.surfaceContainerHigh.withValues(alpha: 0.4),
        child: Icon(Icons.lock_outline_rounded,
            size: 20, color: scheme.onSurfaceVariant),
      );
    }

    return _frame(
      scheme: scheme,
      borderColor: color ?? scheme.outline,
      fill: color == null
          ? scheme.surfaceContainerHigh
          : color.withValues(alpha: 0.16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          FittedBox(
            child: Text(
              subject.characters,
              style: japaneseTextStyle(
                color: color == null ? scheme.onSurfaceVariant : Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (color != null)
            Positioned(
              bottom: 6,
              child: Container(
                height: 6,
                width: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }

  Widget _frame({
    required ColorScheme scheme,
    required Color borderColor,
    required Color fill,
    required Widget child,
  }) {
    final tile = Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: child,
    );
    if (onTap == null) return tile;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: tile,
      ),
    );
  }
}

/// Horizontal legend mapping each SRS stage colour to its label.
class SrsLegend extends StatelessWidget {
  const SrsLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final category in kSrsCategoryOrder)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 9,
                width: 9,
                decoration: BoxDecoration(
                  color: srsCategoryColor(category),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                srsCategoryLabel(category),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
      ],
    );
  }
}



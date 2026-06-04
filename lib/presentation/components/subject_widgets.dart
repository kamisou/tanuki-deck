import 'package:flutter/material.dart';

import '../../core/srs/srs_stage.dart';
import '../../core/theme/app_theme.dart';
import '../../features/subjects/domain/subject.dart';
import '../../l10n/app_localizations.dart';

String subjectLabel(SubjectType type, AppLocalizations l10n) =>
    type == SubjectType.kanji ? l10n.subjectKanji : l10n.subjectVocabulary;

/// Fixed height for a Levels-grid tile.
const double kSubjectTileHeight = 58;

/// Width a tile should occupy on the Levels grid. Single characters are
/// square-ish; multi-character vocabulary gets a wider aspect ratio so its
/// glyphs stay legible — but the widening is capped so a long word can't sprawl.
double subjectTileWidth(Subject subject) {
  final chars = subject.characters.runes.length;
  return (48 + (chars - 1) * 20).clamp(48, 104).toDouble();
}

/// A character tile on the Levels grid, tinted by its spaced-repetition stage.
/// Three states:
///  - **learned** ([category] set): coloured fill/border + a dot beneath;
///  - **available** ([category] null, not [locked]): quiet neutral outline;
///  - **locked**: a faded padlock (prerequisites unmet / level gated).
///
/// The glyph is scaled down to fit, so it never overflows or collides with the
/// stage dot regardless of how wide the tile is.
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

    final Color fill;
    final Color borderColor;
    final Widget content;
    if (locked) {
      fill = scheme.surfaceContainerHigh.withValues(alpha: 0.4);
      borderColor = scheme.outlineVariant;
      content = Center(
        child: Icon(Icons.lock_outline_rounded,
            size: 18, color: scheme.onSurfaceVariant),
      );
    } else {
      fill = color == null
          ? scheme.surfaceContainerHigh
          : color.withValues(alpha: 0.16);
      borderColor = color ?? scheme.outline;
      content = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          subject.characters,
          style: japaneseTextStyle(
            color:
                color == null ? scheme.onSurfaceVariant : Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    Widget tile = Container(
      height: kSubjectTileHeight,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: content,
    );
    if (onTap != null) {
      tile = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: tile,
        ),
      );
    }
    return locked ? Opacity(opacity: 0.5, child: tile) : tile;
  }
}

/// Horizontal legend mapping each SRS stage colour to its label.
class SrsLegend extends StatelessWidget {
  const SrsLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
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
                srsCategoryLabel(category, l10n),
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



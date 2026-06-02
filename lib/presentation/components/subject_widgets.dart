import 'package:flutter/material.dart';

import '../../core/srs/srs_stage.dart';
import '../../core/theme/app_theme.dart';
import '../../features/subjects/domain/subject.dart';

IconData _subjectIcon(SubjectType type) => switch (type) {
      SubjectType.kanji => Icons.translate_rounded,
      SubjectType.vocabulary => Icons.menu_book_rounded,
    };

String subjectLabel(SubjectType type) =>
    type == SubjectType.kanji ? 'Kanji' : 'Vocabulary';

/// Large banner showing a subject's character(s) over its level's signature
/// colour — used in lessons and reviews. Rounded, gradient-filled card.
class CharacterBanner extends StatelessWidget {
  const CharacterBanner({super.key, required this.subject, this.height = 220});

  final Subject subject;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = levelColor(subject.level);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: levelGradient(subject.level),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 16,
            left: 16,
            child: _FrostedPill(
              icon: _subjectIcon(subject.type),
              label: subjectLabel(subject.type),
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: _FrostedPill(label: 'Level ${subject.level}'),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FittedBox(
                child: Text(
                  subject.characters,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 92,
                    fontWeight: FontWeight.w600,
                    height: 1,
                    shadows: [
                      Shadow(color: Color(0x40000000), blurRadius: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Translucent "frosted" pill used to overlay metadata on a coloured banner.
class _FrostedPill extends StatelessWidget {
  const _FrostedPill({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class SubjectTypeBadge extends StatelessWidget {
  const SubjectTypeBadge({super.key, required this.type});

  final SubjectType type;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_subjectIcon(type), size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            subjectLabel(type),
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class SrsStageChip extends StatelessWidget {
  const SrsStageChip({super.key, required this.stage});

  final SrsStage stage;

  @override
  Widget build(BuildContext context) {
    final color = srsCategoryColor(stage.category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        stage.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A subject rendered as a compact card tile (for lists/grids), accented with
/// its level's colour.
class SubjectTile extends StatelessWidget {
  const SubjectTile({super.key, required this.subject, this.onTap});

  final Subject subject;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = levelColor(subject.level);
    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: color, width: 3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subject.characters,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subject.primaryMeaning,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

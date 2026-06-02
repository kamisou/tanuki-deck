import 'package:flutter/material.dart';

import '../../core/srs/srs_stage.dart';
import '../../core/theme/app_theme.dart';
import '../../features/subjects/domain/subject.dart';

Color subjectColor(SubjectType type) => switch (type) {
      SubjectType.kanji => SrsColors.kanji,
      SubjectType.vocabulary => SrsColors.vocabulary,
    };

Color srsCategoryColor(SrsCategory category) => switch (category) {
      SrsCategory.apprentice => SrsColors.apprentice,
      SrsCategory.guru => SrsColors.guru,
      SrsCategory.master => SrsColors.master,
      SrsCategory.enlightened => SrsColors.enlightened,
      SrsCategory.burned => SrsColors.burned,
    };

/// Large coloured banner showing a subject's character(s) — used in lessons and
/// reviews.
class CharacterBanner extends StatelessWidget {
  const CharacterBanner({super.key, required this.subject, this.height = 200});

  final Subject subject;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      color: subjectColor(subject.type),
      alignment: Alignment.center,
      child: Text(
        subject.characters,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 80,
          fontWeight: FontWeight.w500,
          height: 1,
        ),
      ),
    );
  }
}

class SubjectTypeBadge extends StatelessWidget {
  const SubjectTypeBadge({super.key, required this.type});

  final SubjectType type;

  @override
  Widget build(BuildContext context) {
    final label = type == SubjectType.kanji ? 'Kanji' : 'Vocabulary';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: subjectColor(type),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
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

/// A subject character rendered as a small coloured tile (for lists/grids).
class SubjectTile extends StatelessWidget {
  const SubjectTile({super.key, required this.subject, this.onTap});

  final Subject subject;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: subjectColor(subject.type),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subject.characters,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subject.primaryMeaning,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

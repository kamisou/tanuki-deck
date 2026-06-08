import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  group('ReviewState.copyWith', () {
    final base = ReviewState(
      subjectId: 1,
      stage: SrsStage.apprentice1,
      startedAt: DateTime(2026),
      level: 1,
      type: SubjectType.kanji,
      availableAt: DateTime(2026, 1, 2),
    );

    test('leaves a nullable field untouched when not provided', () {
      expect(base.copyWith(stage: SrsStage.guru1).availableAt, base.availableAt);
    });

    test('clears a nullable field when explicitly passed null', () {
      expect(base.copyWith(availableAt: null).availableAt, isNull);
    });

    test('sets a nullable field to a new value', () {
      final at = DateTime(2026, 5, 9);
      expect(base.copyWith(availableAt: at).availableAt, at);
    });
  });
}

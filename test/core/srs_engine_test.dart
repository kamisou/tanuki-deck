import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_engine.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';

void main() {
  const engine = SrsEngine();
  final now = DateTime(2026, 6, 1, 12);

  group('startLesson', () {
    test('enters Apprentice I, due after 4 hours', () {
      final t = engine.startLesson(now: now);
      expect(t.newStage, SrsStage.apprentice1);
      expect(t.availableAt, now.add(const Duration(hours: 4)));
    });
  });

  group('review — correct', () {
    test('advances exactly one stage', () {
      final t = engine.review(
          current: SrsStage.apprentice1, incorrectAnswers: 0, now: now);
      expect(t.newStage, SrsStage.apprentice2);
      expect(t.advanced, isTrue);
      expect(t.availableAt, now.add(SrsStage.apprentice2.interval!));
    });

    test('enlightened + correct → burned with no further review', () {
      final t = engine.review(
          current: SrsStage.enlightened, incorrectAnswers: 0, now: now);
      expect(t.newStage, SrsStage.burned);
      expect(t.availableAt, isNull);
    });
  });

  group('review — incorrect', () {
    test('below Guru drops by ceil(incorrect/2) with penalty 1', () {
      final t = engine.review(
          current: SrsStage.apprentice3, incorrectAnswers: 1, now: now);
      // ceil(1/2)=1, penalty 1 → position 2-1 = 1
      expect(t.newStage, SrsStage.apprentice2);
      expect(t.demoted, isTrue);
    });

    test('at Guru+ applies penalty factor of 2', () {
      final t = engine.review(
          current: SrsStage.guru1, incorrectAnswers: 2, now: now);
      // ceil(2/2)=1, penalty 2 → position 4 - 2 = 2 (Apprentice III)
      expect(t.newStage, SrsStage.apprentice3);
    });

    test('never drops below Apprentice I', () {
      final t = engine.review(
          current: SrsStage.apprentice1, incorrectAnswers: 6, now: now);
      expect(t.newStage, SrsStage.apprentice1);
    });
  });
}

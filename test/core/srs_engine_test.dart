import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_config.dart';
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
      expect(t.availableAt, now.add(SrsStage.apprentice2.defaultInterval!));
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

  group('config — defaults reproduce stock behaviour', () {
    test('no-arg engine uses the stock schedule and penalty', () {
      // The default SrsEngine() must schedule exactly the hard-coded intervals
      // and apply the original Guru+ penalty of 2.
      final t = engine.review(
          current: SrsStage.guru1, incorrectAnswers: 2, now: now);
      // ceil(2/2)=1, penalty 2 → position 4-2 = 2 (Apprentice III), 1d interval.
      expect(t.newStage, SrsStage.apprentice3);
      expect(t.availableAt,
          now.add(SrsStage.apprentice3.defaultInterval!));
      expect(engine.config, SrsConfig.defaults);
    });
  });

  group('config — intervalSpeed scales intervals', () {
    test('half speed halves the next interval', () {
      const engine = SrsEngine(SrsConfig(intervalSpeed: 0.5));
      final t = engine.review(
          current: SrsStage.apprentice1, incorrectAnswers: 0, now: now);
      // Apprentice II default is 8h → 4h at 0.5×.
      expect(t.availableAt, now.add(const Duration(hours: 4)));
    });

    test('applies to startLesson too', () {
      const engine = SrsEngine(SrsConfig(intervalSpeed: 2.0));
      final t = engine.startLesson(now: now);
      // Apprentice I default is 4h → 8h at 2.0×.
      expect(t.availableAt, now.add(const Duration(hours: 8)));
    });
  });

  group('config — lapsePenalty controls Guru+ drop', () {
    test('penalty of 1 drops a single stage at Guru', () {
      const engine = SrsEngine(SrsConfig(lapsePenalty: 1));
      final t = engine.review(
          current: SrsStage.guru1, incorrectAnswers: 2, now: now);
      // ceil(2/2)=1, penalty 1 → position 4-1 = 3 (Apprentice IV).
      expect(t.newStage, SrsStage.apprentice4);
    });

    test('penalty of 3 drops three stages at Guru', () {
      const engine = SrsEngine(SrsConfig(lapsePenalty: 3));
      final t = engine.review(
          current: SrsStage.guru1, incorrectAnswers: 2, now: now);
      // ceil(2/2)=1, penalty 3 → position 4-3 = 1 (Apprentice II).
      expect(t.newStage, SrsStage.apprentice2);
    });

    test('penalty does not apply below Guru', () {
      const engine = SrsEngine(SrsConfig(lapsePenalty: 4));
      final t = engine.review(
          current: SrsStage.apprentice3, incorrectAnswers: 2, now: now);
      // Below Guru the penalty factor is always 1: 2-1 = 1 (Apprentice II).
      expect(t.newStage, SrsStage.apprentice2);
    });
  });

  group('SrsConfig.clamped', () {
    test('clamps out-of-range values into valid bounds', () {
      const c = SrsConfig(intervalSpeed: 99, lapsePenalty: 99);
      final clamped = c.clamped();
      expect(clamped.intervalSpeed, SrsConfig.maxIntervalSpeed);
      expect(clamped.lapsePenalty, SrsConfig.maxLapsePenalty);
    });
  });
}

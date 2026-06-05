import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/grading/data/firebase_ai_meaning_grader.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  const person = Subject(
    id: 4,
    type: SubjectType.kanji,
    level: 1,
    characters: '人',
    meanings: {'en': ['person']},
  );

  const water = Subject(
    id: 5,
    type: SubjectType.vocabulary,
    level: 1,
    characters: '水',
    meanings: {'en': ['water']},
    readings: ['みず'],
  );

  /// Builds a grader whose model is replaced by a canned JSON response, and
  /// captures the prompt it was given.
  ({FirebaseAiMeaningGrader grader, List<String> prompts}) graderReturning(
    String json,
  ) {
    final prompts = <String>[];
    final grader = FirebaseAiMeaningGrader(
      generate: (prompt) async {
        prompts.add(prompt);
        return json;
      },
    );
    return (grader: grader, prompts: prompts);
  }

  group('grade', () {
    test('accepts when the model says so', () async {
      final fixture = graderReturning(jsonEncode({'accepted': true}));
      final grade = await fixture.grader
          .grade(subject: person, answer: 'human', languageCode: 'en');
      expect(grade.accepted, isTrue);
    });

    test('rejects when the model says so', () async {
      final fixture = graderReturning(jsonEncode({'accepted': false}));
      final grade = await fixture.grader
          .grade(subject: person, answer: 'mountain', languageCode: 'en');
      expect(grade.accepted, isFalse);
    });

    test('exact meaning match is accepted without calling the model', () async {
      final fixture = graderReturning('{"accepted": false}');
      // Case- and whitespace-insensitive against the accepted meaning.
      final grade = await fixture.grader
          .grade(subject: person, answer: '  PERSON ', languageCode: 'en');
      expect(grade.accepted, isTrue);
      expect(fixture.prompts, isEmpty);
    });

    test('accent differences match locally without calling the model',
        () async {
      const coracao = Subject(
        id: 6,
        type: SubjectType.kanji,
        level: 1,
        characters: '心',
        meanings: {'pt': ['coração']},
      );
      final fixture = graderReturning('{"accepted": false}');
      // Answer without the accent still matches the accented meaning.
      final grade = await fixture.grader
          .grade(subject: coracao, answer: 'coracao', languageCode: 'pt');
      expect(grade.accepted, isTrue);
      expect(fixture.prompts, isEmpty);
    });

    test('non-matching answer still falls through to the model', () async {
      final fixture = graderReturning(jsonEncode({'accepted': true}));
      final grade = await fixture.grader
          .grade(subject: person, answer: 'human', languageCode: 'en');
      expect(grade.accepted, isTrue);
      expect(fixture.prompts, hasLength(1));
    });

    test('empty answer is rejected without calling the model', () async {
      final fixture = graderReturning('{"accepted": true}');
      final grade = await fixture.grader
          .grade(subject: person, answer: '   ', languageCode: 'en');
      expect(grade.accepted, isFalse);
      expect(fixture.prompts, isEmpty);
    });

    test('throws on garbled model output so the caller can retry', () async {
      final fixture = graderReturning('not json');
      // 'human' isn't an exact accepted meaning, so it reaches the model.
      expect(
        () => fixture.grader
            .grade(subject: person, answer: 'human', languageCode: 'en'),
        throwsFormatException,
      );
    });
  });

  group('grade with AI grading disabled', () {
    /// A grader with the LLM kill-switch off; the generator should never run.
    ({FirebaseAiMeaningGrader grader, List<String> prompts}) disabledGrader() {
      final prompts = <String>[];
      final grader = FirebaseAiMeaningGrader(
        aiGradingEnabled: false,
        generate: (prompt) async {
          prompts.add(prompt);
          return jsonEncode({'accepted': true});
        },
      );
      return (grader: grader, prompts: prompts);
    }

    test('still accepts a deterministic match without calling the model',
        () async {
      final fixture = disabledGrader();
      final grade = await fixture.grader
          .grade(subject: person, answer: '  PERSON ', languageCode: 'en');
      expect(grade.accepted, isTrue);
      expect(fixture.prompts, isEmpty);
    });

    test('rejects a non-matching answer without calling the model', () async {
      final fixture = disabledGrader();
      final grade = await fixture.grader
          .grade(subject: person, answer: 'human', languageCode: 'en');
      expect(grade.accepted, isFalse);
      expect(fixture.prompts, isEmpty);
    });
  });

  group('buildPrompt', () {
    test('frames kanji and includes characters, meanings and answer', () {
      final prompt = FirebaseAiMeaningGrader.buildPrompt(
          person, person.meaningsFor('en'), 'en', 'human');
      expect(prompt, contains('kanji'));
      expect(prompt, contains('人'));
      expect(prompt, contains('person'));
      expect(prompt, contains('human'));
    });

    test('frames vocabulary as a vocabulary word', () {
      final prompt = FirebaseAiMeaningGrader.buildPrompt(
          water, water.meaningsFor('en'), 'en', 'h2o');
      expect(prompt, contains('vocabulary word'));
    });
  });

  group('parseGrade', () {
    test('reads the accepted verdict', () {
      expect(
        FirebaseAiMeaningGrader.parseGrade(jsonEncode({'accepted': true}))
            .accepted,
        isTrue,
      );
      expect(
        FirebaseAiMeaningGrader.parseGrade(jsonEncode({'accepted': false}))
            .accepted,
        isFalse,
      );
    });

    test('throws on empty output', () {
      expect(
        () => FirebaseAiMeaningGrader.parseGrade(''),
        throwsFormatException,
      );
    });
  });
}

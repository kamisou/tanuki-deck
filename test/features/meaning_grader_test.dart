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
    meanings: ['person'],
    lessonPosition: 1,
  );

  const water = Subject(
    id: 5,
    type: SubjectType.vocabulary,
    level: 1,
    characters: '水',
    meanings: ['water'],
    readings: ['みず'],
    lessonPosition: 2,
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
      final fixture = graderReturning(
        jsonEncode({'accepted': true, 'confidence': 0.95}),
      );
      final grade =
          await fixture.grader.grade(subject: person, answer: 'human');
      expect(grade.accepted, isTrue);
      expect(grade.confidence, 0.95);
    });

    test('rejects when the model says so, with feedback', () async {
      final fixture = graderReturning(
        jsonEncode({
          'accepted': false,
          'confidence': 0.9,
          'feedback': 'That means mountain.',
        }),
      );
      final grade =
          await fixture.grader.grade(subject: person, answer: 'mountain');
      expect(grade.accepted, isFalse);
      expect(grade.feedback, 'That means mountain.');
    });

    test('exact meaning match is accepted without calling the model', () async {
      final fixture = graderReturning('{"accepted": false}');
      // Case- and whitespace-insensitive against the accepted meaning.
      final grade =
          await fixture.grader.grade(subject: person, answer: '  PERSON ');
      expect(grade.accepted, isTrue);
      expect(grade.confidence, 1);
      expect(fixture.prompts, isEmpty);
    });

    test('non-matching answer still falls through to the model', () async {
      final fixture = graderReturning(
        jsonEncode({'accepted': true, 'confidence': 0.9}),
      );
      final grade =
          await fixture.grader.grade(subject: person, answer: 'human');
      expect(grade.accepted, isTrue);
      expect(fixture.prompts, hasLength(1));
    });

    test('empty answer is rejected without calling the model', () async {
      final fixture = graderReturning('{"accepted": true}');
      final grade =
          await fixture.grader.grade(subject: person, answer: '   ');
      expect(grade.accepted, isFalse);
      expect(fixture.prompts, isEmpty);
    });

    test('throws on garbled model output so the caller can retry', () async {
      final fixture = graderReturning('not json');
      // 'human' isn't an exact accepted meaning, so it reaches the model.
      expect(
        () => fixture.grader.grade(subject: person, answer: 'human'),
        throwsFormatException,
      );
    });
  });

  group('buildPrompt', () {
    test('frames kanji and includes characters, meanings and answer', () {
      final prompt = FirebaseAiMeaningGrader.buildPrompt(person, 'human');
      expect(prompt, contains('kanji'));
      expect(prompt, contains('人'));
      expect(prompt, contains('person'));
      expect(prompt, contains('human'));
    });

    test('frames vocabulary as a vocabulary word', () {
      final prompt = FirebaseAiMeaningGrader.buildPrompt(water, 'h2o');
      expect(prompt, contains('vocabulary word'));
    });
  });

  group('parseGrade', () {
    test('clamps out-of-range confidence into [0, 1]', () {
      final grade = FirebaseAiMeaningGrader.parseGrade(
        jsonEncode({'accepted': true, 'confidence': 1.7}),
        person,
      );
      expect(grade.confidence, 1.0);
    });

    test('falls back to a hint when a rejection omits feedback', () {
      final grade = FirebaseAiMeaningGrader.parseGrade(
        jsonEncode({'accepted': false, 'confidence': 0.8}),
        person,
      );
      expect(grade.feedback, contains('person'));
    });

    test('throws on empty output', () {
      expect(
        () => FirebaseAiMeaningGrader.parseGrade('', person),
        throwsFormatException,
      );
    });
  });
}

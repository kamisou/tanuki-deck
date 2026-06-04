import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/grading/domain/reading_grader.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  const grader = ReadingGrader();

  const nihon = Subject(
    id: 105,
    type: SubjectType.vocabulary,
    level: 1,
    characters: '日本',
    meanings: {'en': ['japan']},
    readings: ['にほん', 'にっぽん'],
    lessonPosition: 1,
  );

  test('accepts romaji matching an accepted reading', () {
    expect(grader.grade(subject: nihon, answer: 'nihon').accepted, isTrue);
  });

  test('accepts kana directly and katakana input', () {
    expect(grader.grade(subject: nihon, answer: 'にほん').accepted, isTrue);
    expect(grader.grade(subject: nihon, answer: 'ニホン').accepted, isTrue);
  });

  test('accepts any of the listed readings', () {
    expect(grader.grade(subject: nihon, answer: 'nippon').accepted, isTrue);
  });

  test('rejects a wrong reading', () {
    final result = grader.grade(subject: nihon, answer: 'chuugoku');
    expect(result.accepted, isFalse);
    expect(result.normalized, 'ちゅうごく');
  });

  test('rejects empty input', () {
    expect(grader.grade(subject: nihon, answer: '').accepted, isFalse);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/grading/data/stub_meaning_grader.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  const grader = StubMeaningGrader();

  const person = Subject(
    id: 4,
    type: SubjectType.kanji,
    level: 1,
    characters: '人',
    meanings: ['person'],
    lessonPosition: 1,
  );

  Future<bool> accepts(Subject s, String answer) async =>
      (await grader.grade(subject: s, answer: answer)).accepted;

  test('exact match accepted', () async {
    expect(await accepts(person, 'person'), isTrue);
  });

  test('synonym accepted (simulated semantics)', () async {
    expect(await accepts(person, 'human'), isTrue);
  });

  test('ignores leading article and case', () async {
    expect(await accepts(person, 'A Person'), isTrue);
  });

  test('typo within tolerance accepted', () async {
    expect(await accepts(person, 'persen'), isTrue);
  });

  test('unrelated word rejected', () async {
    expect(await accepts(person, 'mountain'), isFalse);
  });

  test('empty answer rejected', () async {
    expect(await accepts(person, '   '), isFalse);
  });
}

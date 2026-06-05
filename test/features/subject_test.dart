import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  Subject subject(Map<String, String> descriptions) => Subject(
        id: 1,
        type: SubjectType.kanji,
        level: 1,
        characters: '火',
        meanings: const {'en': ['fire']},
        descriptions: descriptions,
      );

  group('Subject.descriptionFor', () {
    test('returns the exact language when present', () {
      expect(subject({'en': 'en note', 'pt': 'pt note'}).descriptionFor('pt'),
          'pt note');
    });

    test('falls back to English, then any language', () {
      expect(subject({'en': 'en note'}).descriptionFor('pt'), 'en note');
      expect(subject({'fr': 'fr note'}).descriptionFor('pt'), 'fr note');
    });

    test('returns empty string when there is no description', () {
      expect(subject(const {}).descriptionFor('en'), '');
    });
  });
}

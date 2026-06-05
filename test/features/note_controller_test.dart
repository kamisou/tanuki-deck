import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_providers.dart';
import 'package:japanese_learning_app/features/notes/application/note_providers.dart';
import 'package:japanese_learning_app/features/notes/data/note_data_source.dart';
import 'package:japanese_learning_app/features/notes/domain/subject_note.dart';

/// Records every push/delete so tests can assert what reached storage.
class _FakeNoteSource implements NoteDataSource {
  _FakeNoteSource({this.remote});
  final List<SubjectNote>? remote;
  final List<SubjectNote> pushed = [];
  final List<int> deleted = [];

  @override
  Future<List<SubjectNote>?> pull() async => remote;

  @override
  Future<void> push(SubjectNote note) async => pushed.add(note);

  @override
  Future<void> delete(int subjectId) async => deleted.add(subjectId);
}

void main() {
  final clock = DateTime(2026, 1, 1, 12);

  ProviderContainer makeContainer(NoteDataSource source) {
    final container = ProviderContainer(
      overrides: [
        noteDataSourceProvider.overrideWithValue(source),
        clockProvider.overrideWithValue(() => clock),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('build indexes the remote notes by subject id', () async {
    final container = makeContainer(_FakeNoteSource(remote: [
      SubjectNote(subjectId: 7, text: 'mine', updatedAt: clock),
    ]));

    final notes = await container.read(noteControllerProvider.future);

    expect(notes, {7: 'mine'});
    expect(container.read(noteTextProvider(7)), 'mine');
  });

  test('save trims and pushes a single note', () async {
    final source = _FakeNoteSource();
    final container = makeContainer(source);
    await container.read(noteControllerProvider.future);

    await container.read(noteControllerProvider.notifier).save(3, '  hi  ');

    expect(source.pushed.single.subjectId, 3);
    expect(source.pushed.single.text, 'hi');
    expect(container.read(noteTextProvider(3)), 'hi');
  });

  test('saving a blank note deletes the existing one', () async {
    final source = _FakeNoteSource(remote: [
      SubjectNote(subjectId: 5, text: 'old', updatedAt: clock),
    ]);
    final container = makeContainer(source);
    await container.read(noteControllerProvider.future);

    await container.read(noteControllerProvider.notifier).save(5, '   ');

    expect(source.deleted, [5]);
    expect(container.read(noteTextProvider(5)), '');
  });

  test('saving identical text is a no-op write', () async {
    final source = _FakeNoteSource(remote: [
      SubjectNote(subjectId: 9, text: 'same', updatedAt: clock),
    ]);
    final container = makeContainer(source);
    await container.read(noteControllerProvider.future);

    await container.read(noteControllerProvider.notifier).save(9, 'same');

    expect(source.pushed, isEmpty);
    expect(source.deleted, isEmpty);
  });

  test('clearing an already-absent note writes nothing', () async {
    final source = _FakeNoteSource();
    final container = makeContainer(source);
    await container.read(noteControllerProvider.future);

    await container.read(noteControllerProvider.notifier).save(1, '');

    expect(source.pushed, isEmpty);
    expect(source.deleted, isEmpty);
  });
}

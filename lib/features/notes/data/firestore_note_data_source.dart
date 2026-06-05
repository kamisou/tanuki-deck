import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/subject_note.dart';
import 'note_data_source.dart';

/// Stores the learner's private notes in Cloud Firestore, scoped to one
/// signed-in user.
///
/// Each [SubjectNote] is a document at `users/{userId}/notes/{subjectId}`,
/// mirroring how progress is laid out. The note text lives under `text` and the
/// edit time under a native Firestore [Timestamp].
class FirestoreNoteDataSource implements NoteDataSource {
  FirestoreNoteDataSource(this._firestore, this.userId);

  final FirebaseFirestore _firestore;
  final String userId;

  CollectionReference<Map<String, dynamic>> get _notes =>
      _firestore.collection('users').doc(userId).collection('notes');

  @override
  Future<List<SubjectNote>?> pull() async {
    final snapshot = await _notes.get();
    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.map((d) => _fromDocument(d.data())).toList();
  }

  @override
  Future<void> push(SubjectNote note) async {
    await _notes.doc('${note.subjectId}').set(_toDocument(note));
  }

  @override
  Future<void> delete(int subjectId) async {
    await _notes.doc('$subjectId').delete();
  }

  Map<String, dynamic> _toDocument(SubjectNote note) => {
        'subjectId': note.subjectId,
        'text': note.text,
        'updatedAt': Timestamp.fromDate(note.updatedAt),
      };

  SubjectNote _fromDocument(Map<String, dynamic> json) => SubjectNote(
        subjectId: json['subjectId'] as int,
        text: json['text'] as String? ?? '',
        updatedAt:
            (json['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}

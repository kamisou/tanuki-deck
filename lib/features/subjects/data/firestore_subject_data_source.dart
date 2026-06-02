import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/subject.dart';
import 'subject_data_source.dart';

/// Reads the kanji/vocabulary catalogue from Cloud Firestore.
///
/// Expects a top-level `subjects` collection where each document holds the
/// fields of a [Subject] (see [_fromDoc]). The canonical id is read from the
/// `id` field rather than the document key. The [StubSubjectDataSource] seed is
/// the reference shape for these documents and can be used to populate them.
class FirestoreSubjectDataSource implements SubjectDataSource {
  FirestoreSubjectDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _collection = 'subjects';

  CollectionReference<Map<String, dynamic>> get _subjects =>
      _firestore.collection(_collection);

  @override
  Future<List<Subject>> fetchAll() async {
    final snapshot = await _subjects.get();
    return snapshot.docs.map((d) => _fromDoc(d.data())).toList();
  }

  @override
  Future<List<Subject>> fetchByLevel(int level) async {
    final snapshot = await _subjects.where('level', isEqualTo: level).get();
    return snapshot.docs.map((d) => _fromDoc(d.data())).toList();
  }

  @override
  Future<int> maxLevel() async {
    final snapshot =
        await _subjects.orderBy('level', descending: true).limit(1).get();
    if (snapshot.docs.isEmpty) return 0;
    return (snapshot.docs.first.data()['level'] as num).toInt();
  }

  Subject _fromDoc(Map<String, dynamic> data) {
    List<String> strings(Object? v) =>
        (v as List?)?.map((e) => e as String).toList() ?? const [];
    List<int> ints(Object? v) =>
        (v as List?)?.map((e) => (e as num).toInt()).toList() ?? const [];

    return Subject(
      id: (data['id'] as num).toInt(),
      type: SubjectType.values.byName(data['type'] as String),
      level: (data['level'] as num).toInt(),
      characters: data['characters'] as String,
      meanings: strings(data['meanings']),
      readings: strings(data['readings']),
      componentSubjectIds: ints(data['componentSubjectIds']),
      lessonPosition: (data['lessonPosition'] as num).toInt(),
      meaningMnemonic: data['meaningMnemonic'] as String? ?? '',
      readingMnemonic: data['readingMnemonic'] as String? ?? '',
    );
  }
}

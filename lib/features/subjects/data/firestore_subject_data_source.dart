import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/subject.dart';
import 'subject_data_source.dart';

/// Reads the kanji/vocabulary catalogue from Cloud Firestore.
///
/// Expects a top-level `subjects` collection where each document holds the
/// fields of a [Subject] (see [_fromDoc]) and the document **key is the subject
/// id** (e.g. `subjects/118`). Reads are sliced by level or by id so the whole
/// (potentially large) catalogue is never pulled at once; with Firestore offline
/// persistence enabled, each immutable doc is fetched from the server at most
/// once per device.
class FirestoreSubjectDataSource implements SubjectDataSource {
  FirestoreSubjectDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _collection = 'subjects';

  /// Firestore caps `whereIn` / `FieldPath.documentId in` filters at 30 values,
  /// so larger requests are split into chunks and merged.
  static const _whereInLimit = 30;

  CollectionReference<Map<String, dynamic>> get _subjects =>
      _firestore.collection(_collection);

  @override
  Future<List<Subject>> fetchByLevels(Iterable<int> levels) async {
    final unique = levels.toSet().toList();
    if (unique.isEmpty) return const [];
    final out = <Subject>[];
    for (final chunk in _chunks(unique)) {
      final snapshot = await _subjects.where('level', whereIn: chunk).get();
      out.addAll(snapshot.docs.map((d) => _fromDoc(d.id, d.data())));
    }
    return out;
  }

  @override
  Future<List<Subject>> fetchByIds(Iterable<int> ids) async {
    final unique = ids.toSet().toList();
    if (unique.isEmpty) return const [];
    final out = <Subject>[];
    for (final chunk in _chunks(unique)) {
      final snapshot = await _subjects
          .where(FieldPath.documentId,
              whereIn: chunk.map((id) => '$id').toList())
          .get();
      out.addAll(snapshot.docs.map((d) => _fromDoc(d.id, d.data())));
    }
    return out;
  }

  @override
  Future<int> countSubjectsInLevel(int level) async {
    final snapshot =
        await _subjects.where('level', isEqualTo: level).count().get();
    return snapshot.count ?? 0;
  }

  @override
  Future<int> countKanjiInLevel(int level) async {
    final snapshot = await _subjects
        .where('level', isEqualTo: level)
        .where('type', isEqualTo: SubjectType.kanji.name)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  @override
  Future<int> maxLevel() async {
    final snapshot =
        await _subjects.orderBy('level', descending: true).limit(1).get();
    if (snapshot.docs.isEmpty) return 0;
    return (snapshot.docs.first.data()['level'] as num).toInt();
  }

  Iterable<List<T>> _chunks<T>(List<T> items) sync* {
    for (var i = 0; i < items.length; i += _whereInLimit) {
      yield items.sublist(
          i, i + _whereInLimit > items.length ? items.length : i + _whereInLimit);
    }
  }

  Subject _fromDoc(String docId, Map<String, dynamic> data) {
    List<String> strings(Object? v) =>
        (v as List?)?.map((e) => e as String).toList() ?? const [];
    List<int> ints(Object? v) =>
        (v as List?)?.map((e) => (e as num).toInt()).toList() ?? const [];

    // Accepts both the new language-keyed map (`{en: [...], pt: [...]}`) and the
    // legacy flat array of English strings (wrapped under `'en'`).
    Map<String, List<String>> meaningMap(Object? v) {
      if (v is List) {
        final list = v.map((e) => e as String).toList();
        return list.isEmpty ? const {} : {'en': list};
      }
      if (v is Map) {
        final out = <String, List<String>>{};
        v.forEach((key, value) {
          if (value is List) {
            final list = value.map((e) => e as String).toList();
            if (list.isNotEmpty) out[key as String] = list;
          }
        });
        return out;
      }
      return const {};
    }

    // Language-keyed map of note strings (`{en: '...', pt: '...'}`). Filled in
    // lazily over time, so absent/blank entries are normal — drop empties so the
    // UI can treat an empty map as "no description yet".
    Map<String, String> descriptionMap(Object? v) {
      if (v is! Map) return const {};
      final out = <String, String>{};
      v.forEach((key, value) {
        if (value is String && value.isNotEmpty) out[key as String] = value;
      });
      return out;
    }

    return Subject(
      id: int.parse(docId),
      type: SubjectType.values.byName(data['type'] as String),
      level: (data['level'] as num).toInt(),
      characters: data['characters'] as String,
      meanings: meaningMap(data['meanings']),
      descriptions: descriptionMap(data['descriptions']),
      readings: strings(data['readings']),
      componentSubjectIds: ints(data['componentSubjectIds']),
    );
  }
}

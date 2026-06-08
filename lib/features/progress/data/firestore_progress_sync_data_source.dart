import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/srs/srs_stage.dart';
import '../../subjects/domain/subject.dart';
import '../domain/review_state.dart';
import 'progress_sync_data_source.dart';

/// Syncs the learner's progress to Cloud Firestore, scoped to one signed-in user.
///
/// Each [ReviewState] is stored as a document at
/// `users/{userId}/progress/{subjectId}`. Dates are stored as native Firestore
/// [Timestamp] fields; `level`/`type` are denormalised from the subject so
/// per-level gating and stats can be derived from progress alone, without
/// reading the catalogue.
class FirestoreProgressSyncDataSource implements ProgressSyncDataSource {
  FirestoreProgressSyncDataSource(this._firestore, this.userId);

  final FirebaseFirestore _firestore;
  final String userId;

  CollectionReference<Map<String, dynamic>> get _progress =>
      _firestore.collection('users').doc(userId).collection('progress');

  @override
  Future<List<ReviewState>?> pull() async {
    final snapshot = await _progress.get();
    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.map((d) => _fromDocument(d.data())).toList();
  }

  @override
  Future<void> push(ReviewState state) async {
    await _progress.doc('${state.subjectId}').set(_toDocument(state));
  }

  @override
  Future<void> pushAll(List<ReviewState> states) async {
    if (states.isEmpty) return;
    // A Firestore WriteBatch commits all writes atomically, so a lesson batch
    // never lands partially. The batch stays well under the 500-write cap
    // because lesson batches are bounded (LessonConfig.maxBatchSize).
    final batch = _firestore.batch();
    for (final state in states) {
      batch.set(_progress.doc('${state.subjectId}'), _toDocument(state));
    }
    await batch.commit();
  }

  Map<String, dynamic> _toDocument(ReviewState state) => {
        'subjectId': state.subjectId,
        'stage': state.stage.position,
        'level': state.level,
        'type': state.type.name,
        'startedAt': Timestamp.fromDate(state.startedAt),
        'availableAt': _toTimestamp(state.availableAt),
        'passedAt': _toTimestamp(state.passedAt),
        'burnedAt': _toTimestamp(state.burnedAt),
        'meaningCorrect': state.meaningCorrect,
        'meaningIncorrect': state.meaningIncorrect,
        'readingCorrect': state.readingCorrect,
        'readingIncorrect': state.readingIncorrect,
      };

  ReviewState _fromDocument(Map<String, dynamic> json) => ReviewState(
        subjectId: json['subjectId'] as int,
        stage: SrsStage.fromPosition(json['stage'] as int),
        level: (json['level'] as num).toInt(),
        type: SubjectType.values.byName(json['type'] as String),
        startedAt: _toDate(json['startedAt'])!,
        availableAt: _toDate(json['availableAt']),
        passedAt: _toDate(json['passedAt']),
        burnedAt: _toDate(json['burnedAt']),
        meaningCorrect: json['meaningCorrect'] as int? ?? 0,
        meaningIncorrect: json['meaningIncorrect'] as int? ?? 0,
        readingCorrect: json['readingCorrect'] as int? ?? 0,
        readingIncorrect: json['readingIncorrect'] as int? ?? 0,
      );

  static Timestamp? _toTimestamp(DateTime? date) =>
      date == null ? null : Timestamp.fromDate(date);

  static DateTime? _toDate(Object? value) =>
      value == null ? null : (value as Timestamp).toDate();
}

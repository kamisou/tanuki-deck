import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/review_state.dart';
import 'progress_sync_data_source.dart';

/// Syncs the learner's progress to Cloud Firestore, scoped to one signed-in user.
///
/// Each [ReviewState] is stored as a document at
/// `users/{userId}/progress/{subjectId}`, serialised via [ReviewState.toJson].
class FirestoreProgressSyncDataSource implements ProgressSyncDataSource {
  FirestoreProgressSyncDataSource(this._firestore, this.userId);

  final FirebaseFirestore _firestore;
  final String userId;

  CollectionReference<Map<String, dynamic>> get _progress =>
      _firestore.collection('users').doc(userId).collection('progress');

  @override
  Future<List<ReviewState>?> pull() async {
    final snapshot = await _progress.get();
    // No server copy yet: report none so the repository keeps local progress
    // instead of overwriting it with an empty set.
    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.map((d) => ReviewState.fromJson(d.data())).toList();
  }

  @override
  Future<void> push(List<ReviewState> states) async {
    final batch = _firestore.batch();
    for (final state in states) {
      batch.set(_progress.doc('${state.subjectId}'), state.toJson());
    }
    await batch.commit();
  }
}

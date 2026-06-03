import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/daily_activity.dart';
import 'activity_data_source.dart';

/// Syncs review activity to Cloud Firestore, scoped to one signed-in user.
///
/// Each [DailyActivity] lives at `users/{userId}/activity/{dateKey}`. Increments
/// use [FieldValue.increment] so concurrent sessions accumulate correctly
/// without a read-modify-write round trip.
class FirestoreActivityDataSource implements ActivityDataSource {
  FirestoreActivityDataSource(this._firestore, this.userId);

  final FirebaseFirestore _firestore;
  final String userId;

  CollectionReference<Map<String, dynamic>> get _activity =>
      _firestore.collection('users').doc(userId).collection('activity');

  @override
  Future<List<DailyActivity>?> pull() async {
    final snapshot = await _activity.get();
    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.map((d) => DailyActivity.fromJson(d.data())).toList();
  }

  @override
  Future<void> increment({required String dateKey, required int by}) async {
    await _activity.doc(dateKey).set(
      {'dateKey': dateKey, 'reviews': FieldValue.increment(by)},
      SetOptions(merge: true),
    );
  }
}

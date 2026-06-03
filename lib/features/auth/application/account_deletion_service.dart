import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';

/// Permanently deletes the signed-in user's account and data — entirely
/// client-side, no backend. It removes the Firestore `users/{uid}` subtree this
/// app writes (the `progress` and `activity` subcollections, then the user doc)
/// and finally deletes the Firebase Auth user itself. The caller signs out
/// afterwards (the router then redirects to sign-in).
///
/// This relies on the existing security rule that lets a user read/write their
/// own `users/{uid}` subtree, so the deletes succeed without admin privileges.
///
/// Note: [User.delete] throws `requires-recent-login` when the sign-in is too
/// old; the caller surfaces that as a retry prompt.
class AccountDeletionService {
  AccountDeletionService(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// The per-user subcollections this app creates under `users/{uid}`.
  static const _subcollections = ['progress', 'activity'];

  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userDoc = _firestore.collection('users').doc(user.uid);
    for (final name in _subcollections) {
      final snapshot = await userDoc.collection(name).get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    }
    await userDoc.delete();

    // Delete the auth account last so the data is already gone if this succeeds.
    await user.delete();
  }
}

final accountDeletionServiceProvider = Provider<AccountDeletionService>((ref) {
  return AccountDeletionService(
    ref.watch(firebaseAuthProvider),
    ref.watch(firestoreProvider),
  );
});

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app's shared [FirebaseFirestore] instance.
///
/// Centralised here so every Firestore-backed data source reads from the same
/// instance and tests can swap in a fake (e.g. `fake_cloud_firestore`) with a
/// single override.
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// The app's shared [FirebaseAuth] instance.
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

/// The current Firebase user, emitted as authentication state changes (sign in,
/// sign out, token refresh). Null while unauthenticated.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

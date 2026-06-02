import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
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

/// The app's shared [FirebaseAnalytics] instance. Used directly for event
/// logging and to back the router's [FirebaseAnalyticsObserver] for automatic
/// screen tracking. Overridable in tests with a fake.
final firebaseAnalyticsProvider = Provider<FirebaseAnalytics>((ref) {
  return FirebaseAnalytics.instance;
});

/// The app's shared [FirebaseCrashlytics] instance, for recording non-fatal
/// errors alongside the global handlers wired up in `main`.
final firebaseCrashlyticsProvider = Provider<FirebaseCrashlytics>((ref) {
  return FirebaseCrashlytics.instance;
});

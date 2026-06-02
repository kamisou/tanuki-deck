import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Development-time Firebase configuration.
///
/// Emulators are opt-in via a compile-time flag so production builds can never
/// accidentally point at localhost. Start the suite (`firebase emulators:start`)
/// and run with:
///
/// ```bash
/// flutter run --dart-define=USE_FIREBASE_EMULATORS=true
/// ```
abstract final class FirebaseEnvironment {
  /// Whether to route Firebase services to the local Emulator Suite.
  static const bool useEmulators =
      bool.fromEnvironment('USE_FIREBASE_EMULATORS');

  // Ports mirror the `emulators` block in firebase.json.
  static const int authPort = 9099;
  static const int firestorePort = 8080;

  /// Host the emulators are reachable on. The Android emulator reaches the host
  /// machine's loopback via `10.0.2.2` rather than `localhost`; everything else
  /// uses `localhost`. Override with
  /// `--dart-define=FIREBASE_EMULATOR_HOST=<ip>` (e.g. a LAN IP when testing on
  /// a physical device).
  static String get emulatorHost {
    const override = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
    if (override.isNotEmpty) return override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return 'localhost';
  }
}

/// Points Firebase Auth and Firestore at the local Emulator Suite. Call once,
/// right after `Firebase.initializeApp`, and only when
/// [FirebaseEnvironment.useEmulators] is set.
///
/// Note: Firebase AI Logic (the meaning grader) has no local emulator and still
/// calls the live Gemini backend even in this mode.
Future<void> connectToFirebaseEmulators() async {
  final host = FirebaseEnvironment.emulatorHost;
  await FirebaseAuth.instance
      .useAuthEmulator(host, FirebaseEnvironment.authPort);
  FirebaseFirestore.instance
      .useFirestoreEmulator(host, FirebaseEnvironment.firestorePort);
}

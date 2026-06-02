import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:japanese_learning_app/firebase_options.dart';

import 'app.dart';
import 'core/firebase/firebase_environment.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // In development, route Auth/Firestore to the local Emulator Suite when
  // started with --dart-define=USE_FIREBASE_EMULATORS=true.
  if (FirebaseEnvironment.useEmulators) {
    await connectToFirebaseEmulators();
  }
  // The app gates behind sign-in (Google / Apple) via the router; the catalogue
  // and per-user progress sync read from Firestore. Meaning answers are graded
  // semantically by Gemini (Firebase AI Logic); the subscription flow is backed
  // by the store billing SDK.
  runApp(const ProviderScope(child: JapaneseLearningApp()));
}

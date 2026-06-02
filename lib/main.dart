import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:japanese_learning_app/firebase_options.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // The app gates behind sign-in (Google / Apple) via the router; the catalogue
  // and per-user progress sync read from Firestore. The meaning grader and
  // subscription flow still need their real backends (an LLM and a store
  // billing SDK respectively) wired in via overrides.
  runApp(const ProviderScope(child: JapaneseLearningApp()));
}

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:japanese_learning_app/firebase_options.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // and override the stub providers (subjectDataSourceProvider,
  // progressSyncDataSourceProvider, meaningGraderProvider,
  // subscriptionDataSourceProvider) in the ProviderScope below with their
  // Firebase-backed implementations.
  runApp(const ProviderScope(child: JapaneseLearningApp()));
}

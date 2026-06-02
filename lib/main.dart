import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  // NOTE: when Firebase is wired up, initialise it here before runApp:
  //   WidgetsFlutterBinding.ensureInitialized();
  //   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // and override the stub providers (subjectDataSourceProvider,
  // progressSyncDataSourceProvider, meaningGraderProvider,
  // subscriptionDataSourceProvider) in the ProviderScope below with their
  // Firebase-backed implementations.
  runApp(
    const ProviderScope(
      child: JapaneseLearningApp(),
    ),
  );
}

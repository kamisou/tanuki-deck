import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:japanese_learning_app/firebase_options.dart';

import 'app.dart';
import 'core/firebase/firebase_environment.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider(
            debugToken: String.fromEnvironment('FIREBASE_APPCHECK_DEBUG_TOKEN'),
          )
        : const AndroidPlayIntegrityProvider(),
  );

  // In development, route Auth/Firestore to the local Emulator Suite when
  // started with --dart-define=USE_FIREBASE_EMULATORS=true.
  if (FirebaseEnvironment.useEmulators) {
    await connectToFirebaseEmulators();
  }

  // Crash & error reporting. Don't ship debug-session crashes to the dashboard;
  // collect only in release/profile builds.
  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
  // Route framework errors (build/layout/paint) to Crashlytics, then keep
  // Flutter's default console logging.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    crashlytics.recordFlutterFatalError(details);
    originalOnError?.call(details);
  };
  // Catch errors that escape the Flutter framework (e.g. in async callbacks).
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };

  // Preload Google Fonts so the app doesn't flash a default font in the first screen.
  await GoogleFonts.pendingFonts([
    GoogleFonts.hankenGroteskTextTheme(),
    GoogleFonts.zenKakuGothicNew(),
  ]);

  // The app gates behind Google sign-in via the router; the catalogue
  // and per-user progress sync read from Firestore. Meaning answers are graded
  // semantically by Gemini (Firebase AI Logic); the subscription flow is backed
  // by the store billing SDK.
  runApp(const ProviderScope(child: JapaneseLearningApp()));
}

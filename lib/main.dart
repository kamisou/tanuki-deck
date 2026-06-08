import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:japanese_learning_app/firebase_options.dart';

import 'app.dart';
import 'core/config/remote_config.dart';
import 'core/firebase/firebase_environment.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Persist the (largely immutable) catalogue and progress on-device so each
  // document is fetched from the server at most once, then served from the local
  // cache — the backbone of the paginated, flat-cost loading strategy. Must be
  // set before any Firestore access (including the emulator hook below).
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Locale-aware date formatting (DateFormat) for every supported language.
  await initializeDateFormatting();

  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider(
            debugToken: String.fromEnvironment('FIREBASE_APPCHECK_DEBUG_TOKEN'),
          )
        : const AndroidPlayIntegrityProvider(),
  );

  if (FirebaseEnvironment.useEmulators) {
    await connectToFirebaseEmulators();
  }

  // Pull remotely-tunable settings (e.g. the free level cap) before the first
  // frame; falls back to built-in defaults if the fetch fails.
  await initializeRemoteConfig();

  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    crashlytics.recordFlutterFatalError(details);
    originalOnError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };

  await GoogleFonts.pendingFonts([
    GoogleFonts.hankenGroteskTextTheme(),
    GoogleFonts.zenKakuGothicNew(),
  ]);

  runApp(const ProviderScope(child: JapaneseLearningApp()));
}

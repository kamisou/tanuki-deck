import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:japanese_learning_app/app.dart';
import 'package:japanese_learning_app/core/firebase/firebase_providers.dart';
import 'package:japanese_learning_app/features/progress/application/progress_providers.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/subjects/application/subject_providers.dart';
import 'package:japanese_learning_app/features/subjects/data/stub_subject_data_source.dart';

/// Minimal [User] stand-in: the app only reads [User.uid] off auth state, and
/// the router only checks for a non-null user.
class _FakeUser implements User {
  @override
  String get uid => 'test-user';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() {
    // Keep tests offline & deterministic: don't fetch web fonts at runtime.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('app boots to the dashboard when signed in', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Pretend a user is signed in so the auth gate lets us through,
          // without touching Firebase.
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
          // Keep the test offline: in-memory seed instead of Firestore, and no
          // remote progress sync.
          subjectDataSourceProvider.overrideWithValue(StubSubjectDataSource()),
          progressSyncDataSourceProvider
              .overrideWithValue(NoopProgressSyncDataSource()),
        ],
        child: const JapaneseLearningApp(),
      ),
    );
    // Let the auth state + stubbed catalogue futures resolve.
    await tester.pumpAndSettle();

    expect(find.text('Nihongo'), findsOneWidget);
    expect(find.text('Lessons'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
  });
}

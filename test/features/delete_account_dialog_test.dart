import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:japanese_learning_app/app.dart';
import 'package:japanese_learning_app/core/config/app_config.dart';
import 'package:japanese_learning_app/core/config/remote_config.dart';
import 'package:japanese_learning_app/core/firebase/firebase_providers.dart';
import 'package:japanese_learning_app/features/activity/application/activity_providers.dart';
import 'package:japanese_learning_app/features/activity/data/activity_data_source.dart';
import 'package:japanese_learning_app/features/auth/application/account_deletion_service.dart';
import 'package:japanese_learning_app/features/auth/application/auth_providers.dart';
import 'package:japanese_learning_app/features/auth/data/auth_data_source.dart';
import 'package:japanese_learning_app/features/progress/application/progress_providers.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/subjects/application/subject_providers.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';
import 'package:japanese_learning_app/features/subscription/application/subscription_providers.dart';
import 'package:japanese_learning_app/features/subscription/domain/subscription.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widget_test.mocks.dart';

class _FakeUser implements User {
  @override
  String get uid => 'test-user';
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeAnalytics implements FirebaseAnalytics {
  @override
  Future<void> logScreenView({
    String? screenClass,
    String? screenName,
    Map<String, Object>? parameters,
    AnalyticsCallOptions? callOptions,
  }) async {}
  @override
  Future<void> setUserId({String? id, AnalyticsCallOptions? callOptions}) async {}
  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    List<AnalyticsEventItem>? items,
    AnalyticsCallOptions? callOptions,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeCrashlytics implements FirebaseCrashlytics {
  @override
  Future<void> setUserIdentifier(String identifier) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Stand-ins the fake service never actually calls.
class _UnusedAuth implements FirebaseAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _UnusedFirestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Records the deletion call and a subsequent sign-out.
class _FakeDeletionService extends AccountDeletionService {
  _FakeDeletionService() : super(_UnusedAuth(), _UnusedFirestore());
  bool deleteCalled = false;
  @override
  Future<void> deleteAccount() async {
    deleteCalled = true;
  }
}

class _FakeAuthDataSource implements AuthDataSource {
  bool signedOut = false;
  @override
  Stream<User?> authStateChanges() => Stream.value(_FakeUser());
  @override
  User? get currentUser => _FakeUser();
  @override
  Future<UserCredential> signInWithGoogle() => throw UnimplementedError();
  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}

const _fakeCatalogue = <Subject>[
  Subject(
    id: 1,
    type: SubjectType.kanji,
    level: 1,
    characters: '一',
    meanings: {'en': ['one']},
  ),
];

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    // The profile screen reads SRS settings from SharedPreferences; back it
    // with an in-memory store so the test stays offline.
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Delete account confirm calls the service then signs out',
      (tester) async {
    final catalogue = MockSubjectDataSource();
    when(catalogue.fetchAll()).thenAnswer((_) async => _fakeCatalogue);
    when(catalogue.maxLevel()).thenAnswer((_) async => 1);

    final deletion = _FakeDeletionService();
    final auth = _FakeAuthDataSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
          appConfigProvider.overrideWithValue(AppConfig.defaults),
          authDataSourceProvider.overrideWithValue(auth),
          firebaseAnalyticsProvider.overrideWithValue(_FakeAnalytics()),
          firebaseCrashlyticsProvider.overrideWithValue(_FakeCrashlytics()),
          subjectDataSourceProvider.overrideWithValue(catalogue),
          progressSyncDataSourceProvider
              .overrideWithValue(NoopProgressSyncDataSource()),
          activityDataSourceProvider
              .overrideWithValue(NoopActivityDataSource()),
          // Keep gating offline: free status, no Firestore entitlement stream.
          subscriptionControllerProvider.overrideWith(
            () => _FreeSubscriptionController(),
          ),
          accountDeletionServiceProvider.overrideWithValue(deletion),
        ],
        child: const JapaneseLearningApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open the profile screen and choose Delete account (it sits below all the
    // cards, so scroll it into view first).
    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    // The confirm dialog warns about the subscription and offers Delete.
    expect(find.text('Delete account?'), findsOneWidget);
    expect(
      find.textContaining('cancel it separately', findRichText: true),
      findsOneWidget,
    );

    // Confirm.
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(deletion.deleteCalled, isTrue);
    expect(auth.signedOut, isTrue);
  });

  testWidgets('Cancel does not delete', (tester) async {
    final catalogue = MockSubjectDataSource();
    when(catalogue.fetchAll()).thenAnswer((_) async => _fakeCatalogue);
    when(catalogue.maxLevel()).thenAnswer((_) async => 1);

    final deletion = _FakeDeletionService();
    final auth = _FakeAuthDataSource();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
          appConfigProvider.overrideWithValue(AppConfig.defaults),
          authDataSourceProvider.overrideWithValue(auth),
          firebaseAnalyticsProvider.overrideWithValue(_FakeAnalytics()),
          firebaseCrashlyticsProvider.overrideWithValue(_FakeCrashlytics()),
          subjectDataSourceProvider.overrideWithValue(catalogue),
          progressSyncDataSourceProvider
              .overrideWithValue(NoopProgressSyncDataSource()),
          activityDataSourceProvider
              .overrideWithValue(NoopActivityDataSource()),
          subscriptionControllerProvider.overrideWith(
            () => _FreeSubscriptionController(),
          ),
          accountDeletionServiceProvider.overrideWithValue(deletion),
        ],
        child: const JapaneseLearningApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(deletion.deleteCalled, isFalse);
    expect(auth.signedOut, isFalse);
  });
}

/// Subscription controller stub that reports a free (non-blocking) status
/// without touching the Firestore entitlement stream.
class _FreeSubscriptionController extends SubscriptionController {
  @override
  Future<SubscriptionStatus> build() async => const SubscriptionStatus.free();
}

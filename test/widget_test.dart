import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:japanese_learning_app/app.dart';
import 'package:japanese_learning_app/core/config/app_config.dart';
import 'package:japanese_learning_app/core/config/remote_config.dart';
import 'package:japanese_learning_app/core/firebase/firebase_providers.dart';
import 'package:japanese_learning_app/features/activity/application/activity_providers.dart';
import 'package:japanese_learning_app/features/activity/data/activity_data_source.dart';
import 'package:japanese_learning_app/features/progress/application/progress_providers.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/subjects/application/subject_providers.dart';
import 'package:japanese_learning_app/features/subjects/data/subject_data_source.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'widget_test.mocks.dart';

/// Minimal [User] stand-in: the app only reads [User.uid] off auth state, and
/// the router only checks for a non-null user.
class _FakeUser implements User {
  @override
  String get uid => 'test-user';

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// No-op analytics so the router (its [FirebaseAnalyticsObserver] and user-id
/// sync) can be built without an initialised Firebase app. Methods touched
/// during navigation must return a real Future.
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

/// Mocked catalogue so the app boots without touching Firestore. A tiny but
/// valid two-subject catalogue is enough for the dashboard to render.
@GenerateNiceMocks([MockSpec<SubjectDataSource>()])
const _fakeCatalogue = <Subject>[
  Subject(
    id: 1,
    type: SubjectType.kanji,
    level: 1,
    characters: '一',
    meanings: {'en': ['one']},
  ),
  Subject(
    id: 101,
    type: SubjectType.vocabulary,
    level: 1,
    characters: '一つ',
    meanings: {'en': ['one thing']},
    readings: ['ひとつ'],
    componentSubjectIds: [1],
  ),
];

/// No-op crash reporter for the same reason as [_FakeAnalytics].
class _FakeCrashlytics implements FirebaseCrashlytics {
  @override
  Future<void> setUserIdentifier(String identifier) async {}

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() {
    // Keep tests offline & deterministic: don't fetch web fonts at runtime.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('app boots to the dashboard when signed in', (tester) async {
    final catalogue = MockSubjectDataSource();
    when(catalogue.fetchByLevels(any)).thenAnswer((_) async => _fakeCatalogue);
    when(catalogue.fetchByIds(any)).thenAnswer((_) async => _fakeCatalogue);
    when(catalogue.countKanjiInLevel(any))
        .thenAnswer((inv) async => inv.positionalArguments.first == 1 ? 1 : 0);
    when(catalogue.countSubjectsInLevel(any))
        .thenAnswer((inv) async => inv.positionalArguments.first == 1 ? 2 : 0);
    when(catalogue.maxLevel()).thenAnswer((_) async => 1);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Pretend a user is signed in so the auth gate lets us through,
          // without touching Firebase.
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
          // Use built-in config defaults instead of reaching for Remote Config
          // (FirebaseRemoteConfig.instance) at runtime.
          appConfigProvider.overrideWithValue(AppConfig.defaults),
          // Keep observability off Firebase: the router builds an analytics
          // observer and tags crash reports with the user id at construction.
          firebaseAnalyticsProvider.overrideWithValue(_FakeAnalytics()),
          firebaseCrashlyticsProvider.overrideWithValue(_FakeCrashlytics()),
          // Keep the test offline: mocked catalogue instead of Firestore, and
          // no remote progress sync.
          subjectDataSourceProvider.overrideWithValue(catalogue),
          progressSyncDataSourceProvider
              .overrideWithValue(NoopProgressSyncDataSource()),
          // The signed-in fake user has a uid, so without this the activity
          // store would reach for Firestore. Keep it offline.
          activityDataSourceProvider
              .overrideWithValue(NoopActivityDataSource()),
        ],
        child: const JapaneseLearningApp(),
      ),
    );
    // Let the auth state + stubbed catalogue futures resolve.
    await tester.pumpAndSettle();

    // Lands on the home shell: brand header, both nav tabs, and the lessons
    // card derived from the mocked catalogue.
    expect(find.text('Tanuki Deck'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Levels'), findsOneWidget);
    expect(find.text('lessons unlocked'), findsOneWidget);
  });
}

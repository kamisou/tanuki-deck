import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/lessons/presentation/lessons_screen.dart';
import '../../features/reviews/presentation/reviews_screen.dart';
import '../../features/subscription/presentation/paywall_screen.dart';
import '../firebase/firebase_providers.dart';

const _signInLocation = '/sign-in';

final appRouterProvider = Provider<GoRouter>((ref) {
  final analytics = ref.watch(firebaseAnalyticsProvider);
  final crashlytics = ref.watch(firebaseCrashlyticsProvider);

  // Mirror auth state into a Listenable so the router re-evaluates `redirect`
  // whenever the user signs in or out. Tag crash reports and analytics with the
  // current user so sessions can be correlated across both.
  final authState = ValueNotifier<AsyncValue<User?>>(const AsyncLoading());
  ref.listen(authStateProvider, (_, next) {
    authState.value = next;
    final uid = next.valueOrNull?.uid ?? '';
    crashlytics.setUserIdentifier(uid);
    analytics.setUserId(id: uid.isEmpty ? null : uid);
  }, fireImmediately: true);
  ref.onDispose(authState.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: authState,
    observers: [FirebaseAnalyticsObserver(analytics: analytics)],
    redirect: (context, state) {
      // Don't bounce anywhere until the initial auth check resolves.
      if (authState.value.isLoading) return null;

      final loggedIn = authState.value.valueOrNull != null;
      final atSignIn = state.matchedLocation == _signInLocation;

      if (!loggedIn) return atSignIn ? null : _signInLocation;
      if (atSignIn) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: _signInLocation,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/lessons',
        builder: (context, state) => const LessonsScreen(),
      ),
      GoRoute(
        path: '/reviews',
        builder: (context, state) => const ReviewsScreen(),
      ),
      GoRoute(
        path: '/paywall',
        builder: (context, state) => const PaywallScreen(),
      ),
    ],
  );
});

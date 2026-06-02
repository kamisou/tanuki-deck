import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/auth_data_source.dart';

/// OAuth **web** client id used by Google Sign-In on Android. Supply it at build
/// time with `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` (the "Web client (auto
/// created by Google Service)" id from the Firebase console). Empty means "not
/// configured" — fine on iOS, where the client id comes from the plist. See
/// [AuthDataSource].
const String kGoogleServerClientId =
    String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

final authDataSourceProvider = Provider<AuthDataSource>((ref) {
  return FirebaseAuthDataSource(
    ref.watch(firebaseAuthProvider),
    googleServerClientId:
        kGoogleServerClientId.isEmpty ? null : kGoogleServerClientId,
  );
});

/// Drives the sign-in / sign-out flow, surfacing loading and error state to the
/// UI. Auth *state* (who is signed in) is read from [authStateProvider].
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthDataSource get _source => ref.read(authDataSourceProvider);

  Future<void> signInWithGoogle() => _run(_source.signInWithGoogle);
  Future<void> signInWithApple() => _run(_source.signInWithApple);
  Future<void> signOut() => _run(_source.signOut);

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);

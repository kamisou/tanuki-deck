import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/auth_data_source.dart';

/// OAuth **web** client id (`client_type: 3`) supplied to Google Sign-In as its
/// `serverClientId`, so Firebase is handed an ID token minted for the backend
/// client. Defaults to this project's web client from `google-services.json`;
/// override per flavour with `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.
const String _kGoogleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue:
      '746595624595-ef3ohon7bedmqcvmlsnrcj834tjagd72.apps.googleusercontent.com',
);

final authDataSourceProvider = Provider<AuthDataSource>((ref) {
  return FirebaseAuthDataSource(
    ref.watch(firebaseAuthProvider),
    serverClientId: _kGoogleServerClientId,
  );
});

/// Drives the sign-in / sign-out flow, surfacing loading and error state to the
/// UI. Auth *state* (who is signed in) is read from [authStateProvider].
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  AuthDataSource get _source => ref.read(authDataSourceProvider);

  Future<void> signInWithGoogle() => _run(_source.signInWithGoogle);
  Future<void> signOut() => _run(_source.signOut);

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);

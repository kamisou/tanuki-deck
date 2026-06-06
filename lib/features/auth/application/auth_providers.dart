import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/remote_config.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../data/auth_data_source.dart';

final authDataSourceProvider = Provider<AuthDataSource>((ref) {
  return FirebaseAuthDataSource(
    ref.watch(firebaseAuthProvider),
    serverClientId: ref.watch(appConfigProvider).googleServerClientId,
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

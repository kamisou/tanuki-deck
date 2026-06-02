import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Authentication backed by Firebase Auth.
///
/// Offers Google sign-in only — anonymous sign-in is intentionally not exposed,
/// so every learner is tied to a real, recoverable account.
abstract interface class AuthDataSource {
  Stream<User?> authStateChanges();
  User? get currentUser;

  Future<UserCredential> signInWithGoogle();
  Future<void> signOut();
}

class FirebaseAuthDataSource implements AuthDataSource {
  FirebaseAuthDataSource(this._auth, {this.googleServerClientId});

  final FirebaseAuth _auth;

  /// OAuth **web** client id (from the Firebase console / `google-services.json`).
  /// Required on Android for [GoogleSignIn] to return an `idToken` that Firebase
  /// accepts.
  final String? googleServerClientId;

  /// [GoogleSignIn] must be initialised exactly once before use; cache the call.
  Future<void>? _googleInit;

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  Future<void> _ensureGoogleInitialized() {
    return _googleInit ??=
        GoogleSignIn.instance.initialize(serverClientId: googleServerClientId);
  }

  @override
  Future<UserCredential> signInWithGoogle() async {
    await _ensureGoogleInitialized();
    final account = await GoogleSignIn.instance.authenticate(
      scopeHint: const ['email'],
    );
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Not signed in via Google or unavailable — signing out of Firebase below
      // is what matters.
    }
    await _auth.signOut();
  }
}

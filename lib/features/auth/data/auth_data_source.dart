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
  FirebaseAuthDataSource(this._auth);

  final FirebaseAuth _auth;

  /// [GoogleSignIn] must be initialised exactly once before use; cache the call.
  Future<void>? _googleInit;

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  Future<void> _ensureGoogleInitialized() {
    // No `serverClientId` is passed: on Android the plugin reads the **web**
    // OAuth client (`client_type: 3`) from `google-services.json`, which the
    // google-services Gradle plugin emits as the `default_web_client_id`
    // resource. Passing one here would override that with a value that must be
    // kept in sync by hand. See google_sign_in_android's README.
    return _googleInit ??= GoogleSignIn.instance.initialize();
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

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
  FirebaseAuthDataSource(this._auth, {required this.serverClientId});

  final FirebaseAuth _auth;

  /// The OAuth **web** client id (`client_type: 3`) passed to Google Sign-In so
  /// Firebase receives an ID token audienced for the backend client. Injected
  /// from configuration via `authDataSourceProvider`.
  final String serverClientId;

  /// [GoogleSignIn] must be initialised exactly once before use; cache the call.
  Future<void>? _googleInit;

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  Future<void> _ensureGoogleInitialized() {
    return _googleInit ??=
        GoogleSignIn.instance.initialize(serverClientId: serverClientId);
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
    } catch (_) {}
    await _auth.signOut();
  }
}

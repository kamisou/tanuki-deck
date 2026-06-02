import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Authentication backed by Firebase Auth.
///
/// Offers Google and Apple sign-in only — anonymous sign-in is intentionally
/// not exposed, so every learner is tied to a real, recoverable account.
abstract interface class AuthDataSource {
  Stream<User?> authStateChanges();
  User? get currentUser;

  Future<UserCredential> signInWithGoogle();
  Future<UserCredential> signInWithApple();
  Future<void> signOut();
}

class FirebaseAuthDataSource implements AuthDataSource {
  FirebaseAuthDataSource(this._auth, {this.googleServerClientId});

  final FirebaseAuth _auth;

  /// OAuth **web** client id (from the Firebase console / `google-services.json`).
  /// Required on Android for [GoogleSignIn] to return an `idToken` that Firebase
  /// accepts. Optional on iOS, where the client id comes from the plist.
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
  Future<UserCredential> signInWithApple() async {
    // Firebase requires the SHA-256 of a nonce in the request, and the raw
    // nonce alongside the credential, to defend against replay attacks.
    final rawNonce = _generateNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: const [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
    );

    final oauthCredential = OAuthProvider('apple.com').credential(
      idToken: appleCredential.identityToken,
      rawNonce: rawNonce,
    );
    return _auth.signInWithCredential(oauthCredential);
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Not signed in via Google (e.g. an Apple session) or unavailable —
      // signing out of Firebase below is what matters.
    }
    await _auth.signOut();
  }

  static String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }
}

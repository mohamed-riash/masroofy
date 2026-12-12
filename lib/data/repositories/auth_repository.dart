import 'package:firebase_auth/firebase_auth.dart';

enum AuthFailure {
  invalidEmail,
  weakPassword,
  emailInUse,
  wrongCredentials,
  tooManyRequests,
  network,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure);
  final AuthFailure failure;
}

class AuthRepository {
  AuthRepository([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Also fires when the profile (e.g. display name) changes.
  Stream<User?> userChanges() => _auth.userChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) => _guard(() async {
        await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      });

  Future<void> signUp(String name, String email, String password) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        if (name.trim().isNotEmpty) {
          await cred.user?.updateDisplayName(name.trim());
          await cred.user?.reload();
        }
      });

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> signOut() => _auth.signOut();

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on FirebaseAuthException catch (e) {
      throw AuthException(switch (e.code) {
        'invalid-email' => AuthFailure.invalidEmail,
        'weak-password' => AuthFailure.weakPassword,
        'email-already-in-use' => AuthFailure.emailInUse,
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' ||
        'INVALID_LOGIN_CREDENTIALS' =>
          AuthFailure.wrongCredentials,
        'too-many-requests' => AuthFailure.tooManyRequests,
        'network-request-failed' => AuthFailure.network,
        _ => AuthFailure.unknown,
      });
    }
  }
}

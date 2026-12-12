import 'package:firebase_auth/firebase_auth.dart';

enum AuthFailure {
  invalidEmail,
  weakPassword,
  emailInUse,
  wrongCredentials,
  wrongPassword,
  requiresRecentLogin,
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

  // ---------------------------------------------------------------------------
  // Account management (signed-in user)
  // ---------------------------------------------------------------------------

  User get _user {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException(AuthFailure.unknown);
    return user;
  }

  Future<void> updateDisplayName(String name) => _guard(() async {
        await _user.updateDisplayName(name.trim());
        await _user.reload();
      });

  /// Re-checks the account on the server (e.g. after the user clicked the
  /// verification link) and emits the fresh user on [userChanges].
  Future<void> reload() => _guard(() async {
        await _user.reload();
        // A token refresh guarantees [userChanges] emits the fresh user.
        await _auth.currentUser?.getIdToken(true);
      });

  Future<void> sendEmailVerification() =>
      _guard(() => _user.sendEmailVerification());

  /// Changes the password after confirming the current one.
  Future<void> changePassword(String currentPassword, String newPassword) =>
      _guard(() async {
        await _reauthenticate(currentPassword);
        await _user.updatePassword(newPassword);
      });

  /// Sends a confirmation link to [newEmail]; the address only changes once
  /// the user opens it, so a typo can never lock them out.
  Future<void> changeEmail(String currentPassword, String newEmail) =>
      _guard(() async {
        await _reauthenticate(currentPassword);
        await _user.verifyBeforeUpdateEmail(newEmail.trim());
      });

  /// Deletes the account for good. [wipeData] runs after the password is
  /// confirmed and before the user is removed, while rules still allow it.
  Future<void> deleteAccount(
    String currentPassword,
    Future<void> Function() wipeData,
  ) =>
      _guard(() async {
        await _reauthenticate(currentPassword);
        await wipeData();
        await _user.delete();
      });

  Future<void> _reauthenticate(String password) async {
    final user = _user;
    final email = user.email;
    if (email == null) throw const AuthException(AuthFailure.unknown);
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } on FirebaseAuthException catch (e) {
      if (const {'wrong-password', 'invalid-credential',
              'INVALID_LOGIN_CREDENTIALS', 'user-mismatch'}
          .contains(e.code)) {
        throw const AuthException(AuthFailure.wrongPassword);
      }
      rethrow;
    }
  }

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
        'requires-recent-login' => AuthFailure.requiresRecentLogin,
        'too-many-requests' => AuthFailure.tooManyRequests,
        'network-request-failed' => AuthFailure.network,
        _ => AuthFailure.unknown,
      });
    }
  }
}

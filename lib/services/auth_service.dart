import 'package:firebase_auth/firebase_auth.dart';

class AppUser {
  const AppUser(this.id, this.email);

  final String id;
  final String email;
}

/// A sign-in problem with a message that can be shown to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;
}

abstract interface class AuthService {
  Stream<AppUser?> get userChanges;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  late final Stream<AppUser?> userChanges = _auth.authStateChanges().map(
    (user) => user == null ? null : AppUser(user.uid, user.email ?? ''),
  );

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> signUp(String email, String password) => _guard(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() => _auth.signOut();

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e.code));
    }
  }

  static String _messageFor(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Incorrect email or password.',
    'invalid-email' => 'Enter a valid email address.',
    'email-already-in-use' =>
      'An account already exists for this email. Sign in instead.',
    'weak-password' => 'Choose a stronger password.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many attempts. Please try again later.',
    'network-request-failed' => 'No connection. Check your internet.',
    'operation-not-allowed' || 'configuration-not-found' =>
      'Email sign-in is not switched on for this app yet.',
    _ => 'Something went wrong. Please try again. ($code)',
  };
}

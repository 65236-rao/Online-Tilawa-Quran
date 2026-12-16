import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'api/api_auth_service.dart';
import 'backend/backend.dart';

/// Result of an authentication action.
class AuthResult {
  final bool ok;
  final String? message;

  const AuthResult.success() : ok = true, message = null;
  const AuthResult.failure(this.message) : ok = false;
}

String? validateEmail(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Please enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
    return 'Please enter a valid email';
  }
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Please enter a password';
  if (v.length < 8) return 'Use at least 8 characters';
  return null;
}

/// Authentication wrapper for Firebase and MySQL.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const String _unavailable =
      'Sign-in is not available right now. Please try again later.';

  bool get isAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;

  User? get currentUser => isAvailable ? _auth.currentUser : null;

  Stream<User?> get userChanges =>
      isAvailable ? _auth.userChanges() : Stream<User?>.value(null);

  Future<AuthResult> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!isAvailable) return const AuthResult.failure(_unavailable);

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = cred.user;

      if (user != null) {
        await user.updateDisplayName(name.trim());

        try {
          await user.sendEmailVerification();
        } catch (_) {}

        await user.reload();

        try {
          await Backend.instance.users.ensureProfile(user, name: name.trim());
        } catch (_) {}
      }

      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (_) {
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    if (!isAvailable) return const AuthResult.failure(_unavailable);

    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final u = _auth.currentUser;

      if (u != null) {
        try {
          await Backend.instance.users.ensureProfile(u);
        } catch (_) {}
      }

      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (_) {
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  /// Signs out from both MySQL and Firebase.
  Future<void> signOut() async {
    await ApiAuthService.instance.logout();

    if (isAvailable) {
      await _auth.signOut();
    }
  }

  Future<AuthResult> sendPasswordReset(String email) async {
    if (!isAvailable) return const AuthResult.failure(_unavailable);

    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (_) {
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  Future<AuthResult> resendVerification() async {
    final user = currentUser;
    if (user == null) return const AuthResult.failure(_unavailable);

    try {
      await user.sendEmailVerification();
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (_) {
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  /// Permanently deletes the signed-in account.
  Future<AuthResult> deleteAccount(String password) async {
    final user = currentUser;
    final email = user?.email;

    if (user == null || email == null) {
      return const AuthResult.failure('You are not signed in.');
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );

      await user.reauthenticateWithCredential(credential);

      try {
        await Backend.instance.users.deleteMyData();
      } catch (_) {}

      await user.delete();
      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (_) {
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled for this app yet.';
      case 'requires-recent-login':
        return 'Please sign in again and retry.';
      default:
        return 'Something went wrong (${e.code}). Please try again.';
    }
  }
}

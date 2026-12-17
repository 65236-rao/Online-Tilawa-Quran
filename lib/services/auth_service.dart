import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'backend/backend.dart';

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
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  User? get currentUser => isAvailable ? _auth.currentUser : null;

  Stream<User?> get userChanges =>
      isAvailable ? _auth.userChanges() : Stream<User?>.value(null);

  Future<AuthResult> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
  }) async {
    if (!isAvailable) return const AuthResult.failure(_unavailable);

    if (!['student', 'teacher'].contains(role)) {
      return const AuthResult.failure('Invalid registration role.');
    }

    User? user;

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      user = credential.user;
      if (user == null) {
        return const AuthResult.failure('Could not create your account.');
      }

      await user.updateDisplayName(name.trim());

      await _db.collection('users').doc(user.uid).set({
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'role': role,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _auth.signOut();

      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (e) {
      try {
        if (user != null) {
          await user.delete();
        }
      } catch (_) {}

      await _auth.signOut();

      return const AuthResult.failure(
        'Registration could not be completed. Please try again.',
      );
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
    String? expectedRole,
  }) async {
    if (!isAvailable) return const AuthResult.failure(_unavailable);

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        return const AuthResult.failure('Account not found.');
      }

      final doc = await _db.collection('users').doc(user.uid).get();

      if (!doc.exists) {
        await _auth.signOut();
        return const AuthResult.failure(
          'Your account profile is missing. Contact the administrator.',
        );
      }

      final data = doc.data()!;
      final role = data['role'] as String?;
      final status = data['status'] as String?;

      if (status != 'active') {
        await _auth.signOut();

        if (status == 'pending') {
          return const AuthResult.failure(
            'Your account is waiting for admin approval.',
          );
        }

        if (status == 'rejected') {
          return const AuthResult.failure(
            'Your registration was not approved. Contact the administrator.',
          );
        }

        return const AuthResult.failure(
          'Your account is inactive. Contact the administrator.',
        );
      }

      if (!['student', 'teacher', 'admin'].contains(role)) {
        await _auth.signOut();
        return const AuthResult.failure(
          'Your account role is invalid. Contact the administrator.',
        );
      }

      if (expectedRole != null && role != expectedRole) {
        await _auth.signOut();
        return const AuthResult.failure(
          'The selected account type does not match your registered role.',
        );
      }

      return const AuthResult.success();
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_message(e));
    } catch (_) {
      await _auth.signOut();
      return const AuthResult.failure(
        'Something went wrong. Please try again.',
      );
    }
  }

  Future<void> signOut() async {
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

      await Backend.instance.users.deleteMyData();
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

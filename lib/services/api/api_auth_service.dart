import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/fb.dart';

class ApiAuthResult {
  final bool ok;
  final String message;
  final String? role;
  final String? name;

  ApiAuthResult({required this.ok, required this.message, this.role, this.name});
}

/// Login / registration through Firebase Authentication.
/// The user's profile (name, role, status) lives in Firestore `users/{id}`.
class ApiAuthService {
  ApiAuthService._();

  static final ApiAuthService instance = ApiAuthService._();

  Future<ApiAuthResult> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String role = 'student',
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    final selectedRole = role.trim().toLowerCase();

    if (cleanName.isEmpty || cleanEmail.isEmpty || password.isEmpty) {
      return ApiAuthResult(
        ok: false,
        message: 'Full name, email and password are required.',
      );
    }
    if (password.length < 8) {
      return ApiAuthResult(
        ok: false,
        message: 'Password must be at least 8 characters.',
      );
    }
    if (!['student', 'teacher'].contains(selectedRole)) {
      return ApiAuthResult(
        ok: false,
        message: 'Account type must be student or teacher.',
      );
    }

    try {
      final cred = await Fb.auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      await Fb.insert('users', {
        'auth_uid': cred.user!.uid,
        'full_name': cleanName,
        'email': cleanEmail,
        'phone': (phone ?? '').trim().isEmpty ? null : phone!.trim(),
        'role': selectedRole,
        'status': 'pending',
      });
      await Fb.auth.signOut();
      return ApiAuthResult(
        ok: true,
        message: 'Application submitted successfully. Pending admin approval.',
      );
    } catch (e) {
      return ApiAuthResult(ok: false, message: Fb.friendlyAuthError(e));
    }
  }

  Future<ApiAuthResult> login({
    required String email,
    required String password,
    /// Optional: when given, the account must have this role. Normally the
    /// role is read from the account itself.
    String? expectedRole,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return ApiAuthResult(
        ok: false,
        message: 'Email and password are required.',
      );
    }

    try {
      final cred = await Fb.auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final rows = await Fb.where('users', 'auth_uid', cred.user!.uid);
      if (rows.isEmpty) {
        await Fb.auth.signOut();
        return ApiAuthResult(ok: false, message: 'Account not found.');
      }
      final user = rows.first;
      final status = (user['status'] ?? 'pending').toString();
      final role = (user['role'] ?? 'student').toString().toLowerCase();

      if (status != 'active') {
        await Fb.auth.signOut();
        final msg = switch (status) {
          'pending' => 'Your account is pending administrator approval.',
          'inactive' => 'Your account is inactive.',
          _ => 'Your account is not approved.',
        };
        return ApiAuthResult(
          ok: false,
          message: msg,
          role: role,
          name: (user['full_name'] ?? '').toString(),
        );
      }

      if (expectedRole != null && role != expectedRole) {
        await Fb.auth.signOut();
        await _clearPrefs();
        return ApiAuthResult(
          ok: false,
          message:
              'This account is registered as ${role[0].toUpperCase()}${role.substring(1)}. Choose that account type and try again.',
        );
      }

      await Fb.ensureUidMap(Fb.toInt(user['id']));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_token', cred.user!.uid);
      await prefs.setString('api_role', role);
      await prefs.setString('api_user_id', '${user['id']}');
      await prefs.setString('api_user_name', (user['full_name'] ?? '').toString());

      await Fb.log('login', '${user['full_name']} signed in as $role');

      return ApiAuthResult(ok: true, message: 'Login successful.');
    } on FirebaseAuthException catch (e) {
      return ApiAuthResult(ok: false, message: Fb.friendlyAuthError(e));
    } catch (e) {
      return ApiAuthResult(ok: false, message: Fb.friendlyAuthError(e));
    }
  }

  Future<String?> getCurrentRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (Fb.auth.currentUser == null) return null;
    return prefs.getString('api_role');
  }

  Future<String?> getCurrentName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_user_name');
  }

  Future<String?> getCurrentToken() async {
    final prefs = await SharedPreferences.getInstance();
    if (Fb.auth.currentUser == null) return null;
    return prefs.getString('api_token');
  }

  Future<void> logout() async {
    try {
      await Fb.auth.signOut();
    } catch (_) {}
    await _clearPrefs();
  }

  Future<void> _clearPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('api_token');
    await prefs.remove('api_role');
    await prefs.remove('api_user_id');
    await prefs.remove('api_user_name');
  }
}

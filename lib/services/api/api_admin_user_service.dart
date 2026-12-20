import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import '../firebase/fb.dart';

class ApiAdminUserService {
  ApiAdminUserService._();

  static final ApiAdminUserService instance = ApiAdminUserService._();

  Future<List<Map<String, dynamic>>> getAllUsers() async {
    await Fb.requireRole(['admin', 'teacher']);
    final rows = await Fb.all('users');
    rows.sort(Fb.byIdDesc);
    return rows;
  }

  /// Creates a Firebase Auth account without signing the admin out,
  /// by using a second Firebase app instance.
  Future<String> _createAuthUser(String email, String password) async {
    FirebaseApp app;
    try {
      app = Firebase.app('adminHelper');
    } catch (_) {
      app = await Firebase.initializeApp(
        name: 'adminHelper',
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final auth = FirebaseAuth.instanceFor(app: app);
    try {
      final cred = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!.uid;
    } finally {
      await auth.signOut();
    }
  }

  Future<String> createTeacher({
    required String fullName,
    required String email,
    required String password,
  }) =>
      createUser(
        fullName: fullName,
        email: email,
        password: password,
        role: 'teacher',
      );

  Future<String> updateUserStatus({
    required int userId,
    required String status,
  }) async {
    if (!['active', 'inactive', 'pending', 'rejected'].contains(status)) {
      throw Exception('Invalid account status.');
    }
    await Fb.requireRole(['admin']);
    final u = await Fb.getById('users', userId);
    await Fb.update('users', userId, {'status': status, 'updated_at': Fb.nowIso()});
    if (status == 'active') {
      await Fb.notify(userId, 'Account approved',
          'Welcome to Tilawa! Your account is now active.');
    }
    await Fb.log('user_status', '${u?['full_name'] ?? 'User'} set to $status');
    return 'Account updated successfully.';
  }

  Future<String> createUser({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    if (!['student', 'teacher'].contains(role)) {
      throw Exception('Invalid role.');
    }
    await Fb.requireRole(['admin']);
    final cleanEmail = email.trim().toLowerCase();
    if (fullName.trim().isEmpty || cleanEmail.isEmpty || password.length < 8) {
      throw Exception('Enter valid details. Password must be at least 8 characters.');
    }
    try {
      final uid = await _createAuthUser(cleanEmail, password);
      await Fb.insert('users', {
        'auth_uid': uid,
        'full_name': fullName.trim(),
        'email': cleanEmail,
        'phone': null,
        'role': role,
        'status': 'active',
      });
    } catch (e) {
      throw Exception(Fb.friendlyAuthError(e));
    }
    await Fb.log('user_created', 'Created $role "${fullName.trim()}"');
    return '${role[0].toUpperCase()}${role.substring(1)} account created successfully.';
  }

  /// Removes the user's profile and data. (The Firebase login itself can
  /// only be removed from the Firebase console; without a profile it
  /// can no longer sign in to the app.)
  Future<String> deleteUser({required int userId}) async {
    await Fb.requireRole(['admin']);
    if (userId == await Fb.myId()) {
      throw Exception('You cannot delete your own account.');
    }
    final u = await Fb.getById('users', userId);
    await Fb.delete('users', userId);
    await Fb.deleteWhere('enrollments', 'student_id', userId);
    await Fb.deleteWhere('lesson_progress', 'student_id', userId);
    await Fb.deleteWhere('notifications', 'user_id', userId);
    await Fb.log('user_deleted', 'Deleted ${u?['full_name'] ?? 'user'}');
    return 'Account deleted.';
  }

  Future<String> updateUser({
    required int userId,
    required String fullName,
    required String email,
    String? role,
    String? status,
  }) async {
    await Fb.requireRole(['admin']);
    await Fb.update('users', userId, {
      'full_name': fullName.trim(),
      if (role != null) 'role': role,
      if (status != null) 'status': status,
      'updated_at': Fb.nowIso(),
    });
    return 'User updated successfully.';
  }
}

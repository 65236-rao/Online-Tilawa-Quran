import '../firebase/fb.dart';

class ApiProfileService {
  ApiProfileService._();

  static final ApiProfileService instance = ApiProfileService._();

  Future<Map<String, dynamic>> getProfile(String userId) async {
    final user = await Fb.getById('users', int.tryParse(userId) ?? 0);
    if (user == null) throw Exception('Unable to load profile.');
    return user;
  }

  Future<void> updateProfile({
    required String userId,
    required String fullName,
    String? email,
  }) async {
    final id = int.tryParse(userId) ?? 0;
    if (id != await Fb.myId() && await Fb.myRole() != 'admin') {
      throw Exception('You can only edit your own profile.');
    }
    if (fullName.trim().isEmpty) throw Exception('Name is required.');
    // Email is the Firebase login; only the stored name is editable here.
    await Fb.update('users', id, {
      'full_name': fullName.trim(),
      'updated_at': Fb.nowIso(),
    });
  }
}

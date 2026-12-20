import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small helper around Firebase used by every service in services/api.
///
/// Data model: one Firestore collection per old MySQL table (users, courses,
/// enrollments, lessons, ...). Every document keeps a numeric `id` field and
/// uses that number as its document id, so the screens (which pass int ids
/// around) keep working unchanged. Dates are stored as ISO-8601 strings.
class Fb {
  Fb._();

  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static FirebaseAuth get auth => FirebaseAuth.instance;

  static CollectionReference<Map<String, dynamic>> col(String name) =>
      db.collection(name);

  static String nowIso() => DateTime.now().toIso8601String();

  static String today() {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  /// Next auto-increment id for a collection (like MySQL AUTO_INCREMENT).
  static Future<int> nextId(String collection) async {
    final ref = col('counters').doc(collection);
    return db.runTransaction<int>((tx) async {
      final snap = await tx.get(ref);
      final current = (snap.data()?['value'] as num?)?.toInt() ?? 0;
      final next = current + 1;
      tx.set(ref, {'value': next});
      return next;
    });
  }

  /// Inserts [data] with a fresh numeric id and returns the stored map.
  static Future<Map<String, dynamic>> insert(
    String collection,
    Map<String, dynamic> data,
  ) async {
    final id = await nextId(collection);
    final row = <String, dynamic>{
      ...data,
      'id': id,
      'created_at': data['created_at'] ?? nowIso(),
    };
    await col(collection).doc('$id').set(row);
    return row;
  }

  static Future<Map<String, dynamic>?> getById(String collection, int id) async {
    final snap = await col(collection).doc('$id').get();
    if (!snap.exists) return null;
    return Map<String, dynamic>.from(snap.data()!);
  }

  static Future<void> update(
    String collection,
    int id,
    Map<String, dynamic> data,
  ) =>
      col(collection).doc('$id').update(data);

  static Future<void> delete(String collection, int id) =>
      col(collection).doc('$id').delete();

  static Future<List<Map<String, dynamic>>> all(String collection) async {
    final snap = await col(collection).get();
    return snap.docs.map((d) => Map<String, dynamic>.from(d.data())).toList();
  }

  /// Simple equality query (single field, so no composite index is needed).
  static Future<List<Map<String, dynamic>>> where(
    String collection,
    String field,
    Object? value,
  ) async {
    final snap = await col(collection).where(field, isEqualTo: value).get();
    return snap.docs.map((d) => Map<String, dynamic>.from(d.data())).toList();
  }

  /// Equality query on a list of values (chunks of 30, Firestore's limit).
  static Future<List<Map<String, dynamic>>> whereIn(
    String collection,
    String field,
    List<Object?> values,
  ) async {
    final out = <Map<String, dynamic>>[];
    final unique = values.toSet().toList();
    for (var i = 0; i < unique.length; i += 30) {
      final chunk = unique.sublist(i, (i + 30).clamp(0, unique.length));
      if (chunk.isEmpty) continue;
      final snap = await col(collection).where(field, whereIn: chunk).get();
      out.addAll(snap.docs.map((d) => Map<String, dynamic>.from(d.data())));
    }
    return out;
  }

  static Future<void> deleteWhere(
    String collection,
    String field,
    Object? value,
  ) async {
    final snap = await col(collection).where(field, isEqualTo: value).get();
    for (final d in snap.docs) {
      await d.reference.delete();
    }
  }

  static int toInt(Object? v) {
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  static int byIdDesc(Map<String, dynamic> a, Map<String, dynamic> b) =>
      toInt(b['id']).compareTo(toInt(a['id']));

  static int byIdAsc(Map<String, dynamic> a, Map<String, dynamic> b) =>
      toInt(a['id']).compareTo(toInt(b['id']));

  // ---------------------------------------------------------------------
  // Current session (kept in SharedPreferences, same keys as before so
  // screens that read them directly keep working).
  // ---------------------------------------------------------------------

  static Future<int> myId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = int.tryParse(prefs.getString('api_user_id') ?? '') ?? 0;
    if (id == 0 || auth.currentUser == null) {
      throw Exception('Please log in again.');
    }
    return id;
  }

  /// Links the signed-in Firebase user to their numeric account id
  /// (uid_map/{uid}); the security rules use it to look up role and status.
  static Future<void> ensureUidMap(int userId) async {
    final uid = auth.currentUser?.uid;
    if (uid == null || userId <= 0) return;
    try {
      final ref = col('uid_map').doc(uid);
      final snap = await ref.get();
      if (!snap.exists || toInt(snap.data()?['user_id']) != userId) {
        await ref.set({'user_id': userId});
      }
    } catch (e) {
      // ignore: avoid_print
      print('ensureUidMap failed: $e');
    }
  }

  static Future<String> myRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_role') ?? '';
  }

  static Future<Map<String, dynamic>> me() async {
    final user = await getById('users', await myId());
    if (user == null) throw Exception('Account not found.');
    return user;
  }

  static Future<void> requireRole(List<String> roles) async {
    final role = await myRole();
    if (!roles.contains(role)) {
      throw Exception('You do not have permission to do this.');
    }
  }

  // Lookup caches for joins (course titles, user names).
  static Future<Map<int, Map<String, dynamic>>> usersById(
    Iterable<Object?> ids,
  ) async {
    final list = ids.map(toInt).where((i) => i > 0).toList();
    if (list.isEmpty) return {};
    final rows = await whereIn('users', 'id', list);
    return {for (final r in rows) toInt(r['id']): r};
  }

  static Future<Map<int, Map<String, dynamic>>> coursesById(
    Iterable<Object?> ids,
  ) async {
    final list = ids.map(toInt).where((i) => i > 0).toList();
    if (list.isEmpty) return {};
    final rows = await whereIn('courses', 'id', list);
    return {for (final r in rows) toInt(r['id']): r};
  }

  /// Records an action for the admin "Activity" tab.
  static Future<void> log(String action, String details) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await insert('activity_log', {
        'user_id': int.tryParse(prefs.getString('api_user_id') ?? ''),
        'user_name': prefs.getString('api_user_name') ?? '',
        'action': action,
        'details': details,
      });
    } catch (_) {}
  }

  /// Sends a notification to one user.
  static Future<void> notify(int userId, String title, String message) async {
    try {
      await insert('notifications', {
        'user_id': userId,
        'title': title,
        'message': message,
        'is_read': false,
      });
    } catch (_) {}
  }

  static String friendlyAuthError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Email is already registered.';
        case 'invalid-email':
          return 'Enter a valid email address.';
        case 'weak-password':
          return 'Password is too weak. Use at least 8 characters.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'INVALID_LOGIN_CREDENTIALS':
          return 'Invalid email or password.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a minute and try again.';
        case 'network-request-failed':
          return 'No internet connection.';
        case 'operation-not-allowed':
          return 'Email/password sign-in is not enabled in Firebase yet.';
      }
      return e.message ?? 'Authentication failed.';
    }
    final s = e.toString();
    return s.startsWith('Exception: ') ? s.substring(11) : s;
  }
}

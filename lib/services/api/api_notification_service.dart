import '../firebase/fb.dart';

class ApiNotificationService {
  ApiNotificationService._();

  static final ApiNotificationService instance = ApiNotificationService._();

  Future<List<Map<String, dynamic>>> getMine() async {
    final rows = await Fb.where('notifications', 'user_id', await Fb.myId());
    rows.sort(Fb.byIdDesc);
    return rows;
  }

  Future<int> broadcast({
    required String title,
    required String message,
    String? role,
  }) async {
    await Fb.requireRole(['admin']);
    var users = await Fb.all('users');
    users = users.where((u) => u['status'] == 'active').toList();
    if (role != null && role.isNotEmpty && role != 'all') {
      users = users.where((u) => u['role'] == role).toList();
    }
    for (final u in users) {
      await Fb.notify(Fb.toInt(u['id']), title, message);
    }
    await Fb.insert('broadcasts', {
      'title': title,
      'message': message,
      'role': role ?? 'all',
      'recipients': users.length,
    });
    await Fb.log('broadcast', 'Sent "$title" to ${users.length} user(s)');
    return users.length;
  }

  Future<int> announceToCourse({
    required int courseId,
    required String title,
    required String message,
  }) async {
    await Fb.requireRole(['teacher', 'admin']);
    final enr = (await Fb.where('enrollments', 'course_id', courseId))
        .where((e) => e['status'] == 'approved')
        .toList();
    for (final e in enr) {
      await Fb.notify(Fb.toInt(e['student_id']), title, message);
    }
    await Fb.log('announcement', 'Announced "$title" to ${enr.length} student(s)');
    return enr.length;
  }

  Future<List<Map<String, dynamic>>> getAllForAdmin() async {
    await Fb.requireRole(['admin']);
    final rows = await Fb.all('broadcasts');
    rows.sort(Fb.byIdDesc);
    return rows;
  }

  Future<List<Map<String, dynamic>>> getActivity() async {
    await Fb.requireRole(['admin']);
    final snap = await Fb.col('activity_log')
        .orderBy('id', descending: true)
        .limit(200)
        .get();
    return snap.docs.map((d) => Map<String, dynamic>.from(d.data())).toList();
  }

  Future<void> markRead(int id) async {
    await Fb.update('notifications', id, {'is_read': true});
  }
}

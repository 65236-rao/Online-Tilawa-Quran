import '../firebase/fb.dart';

class ApiAttendanceService {
  ApiAttendanceService._();

  static final ApiAttendanceService instance = ApiAttendanceService._();

  Future<void> markAttendance({
    required int courseId,
    required int studentId,
    required String attendanceDate,
    required String status,
    String remarks = '',
  }) async {
    await Fb.requireRole(['teacher', 'admin']);
    if (!['present', 'absent', 'late', 'excused'].contains(status)) {
      throw Exception('Invalid attendance status.');
    }
    // One record per (course, student, date): document id encodes that.
    final docId = 'c${courseId}_s${studentId}_$attendanceDate';
    final ref = Fb.col('attendance').doc(docId);
    final snap = await ref.get();
    final id = snap.exists
        ? Fb.toInt(snap.data()!['id'])
        : await Fb.nextId('attendance');
    await ref.set({
      'id': id,
      'course_id': courseId,
      'student_id': studentId,
      'marked_by': await Fb.myId(),
      'attendance_date': attendanceDate,
      'status': status,
      'remarks': remarks,
      'created_at': snap.data()?['created_at'] ?? Fb.nowIso(),
    });
  }

  Future<List<Map<String, dynamic>>> getForCourse(int courseId) async {
    await Fb.myId();
    var rows = await Fb.where('attendance', 'course_id', courseId);
    if (await Fb.myRole() == 'student') {
      final me = await Fb.myId();
      rows = rows.where((r) => Fb.toInt(r['student_id']) == me).toList();
    }
    final users = await Fb.usersById(rows.map((r) => r['student_id']));
    rows.sort((a, b) => '${b['attendance_date']}'.compareTo('${a['attendance_date']}'));
    return [
      for (final r in rows)
        {
          ...r,
          'student_name': users[Fb.toInt(r['student_id'])]?['full_name'] ?? 'Student',
        },
    ];
  }
}

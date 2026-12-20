import '../firebase/fb.dart';

/// Adds course/student/teacher names to enrollment rows.
Future<List<Map<String, dynamic>>> joinEnrollments(
  List<Map<String, dynamic>> rows,
) async {
  final courses = await Fb.coursesById(rows.map((e) => e['course_id']));
  final userIds = <Object?>[
    ...rows.map((e) => e['student_id']),
    ...courses.values.map((c) => c['teacher_id']),
  ];
  final users = await Fb.usersById(userIds);
  rows.sort(Fb.byIdDesc);
  return [
    for (final e in rows)
      () {
        final c = courses[Fb.toInt(e['course_id'])] ?? const {};
        final s = users[Fb.toInt(e['student_id'])] ?? const {};
        final t = users[Fb.toInt(c['teacher_id'])] ?? const {};
        return <String, dynamic>{
          ...e,
          'enrollment_id': e['id'],
          'course_title': c['title'] ?? 'Course',
          'title': c['title'] ?? 'Course',
          'description': c['description'] ?? '',
          'level': c['level'] ?? '',
          'course_level': c['level'] ?? '',
          'course_status': c['status'],
          'teacher_id': c['teacher_id'],
          'teacher_name': t['full_name'] ?? 'Tilawa Academy',
          'student_name': s['full_name'] ?? 'Student',
          'student_email': s['email'] ?? '',
        };
      }(),
  ];
}

class ApiEnrollmentService {
  ApiEnrollmentService._();

  static final ApiEnrollmentService instance = ApiEnrollmentService._();

  Future<Map<String, dynamic>> enroll(int courseId) async {
    await Fb.requireRole(['student']);
    final myId = await Fb.myId();
    final course = await Fb.getById('courses', courseId);
    if (course == null || course['status'] != 'published') {
      throw Exception('Course not found or not available.');
    }
    final existing = (await Fb.where('enrollments', 'student_id', myId))
        .where((e) => Fb.toInt(e['course_id']) == courseId)
        .toList();
    if (existing.isNotEmpty) {
      final st = existing.first['status'];
      if (st == 'rejected') {
        await Fb.update('enrollments', Fb.toInt(existing.first['id']), {
          'status': 'pending',
          'enrolled_at': Fb.nowIso(),
        });
        return {
          'success': true,
          'message': 'Enrollment request sent again. Waiting for approval.',
        };
      }
      throw Exception(st == 'pending'
          ? 'You already requested this course. Waiting for approval.'
          : 'You are already enrolled in this course.');
    }
    final row = await Fb.insert('enrollments', {
      'course_id': courseId,
      'student_id': myId,
      'status': 'pending',
      'enrolled_at': Fb.nowIso(),
    });
    await Fb.log('enrollment_request', 'Requested to join "${course['title']}"');
    return {
      'success': true,
      'message': 'Enrollment request submitted. Waiting for approval.',
      'enrollment': row,
    };
  }

  Future<List<Map<String, dynamic>>> getMyEnrollments() async {
    final rows = await Fb.where('enrollments', 'student_id', await Fb.myId());
    return joinEnrollments(rows);
  }

  /// Student leaves a course (removes enrollment and its lesson progress).
  Future<void> leave(int enrollmentId) async {
    final e = await Fb.getById('enrollments', enrollmentId);
    if (e == null) return;
    final myId = await Fb.myId();
    if (Fb.toInt(e['student_id']) != myId) {
      throw Exception('Not allowed.');
    }
    await Fb.delete('enrollments', enrollmentId);
    final progress = await Fb.where('lesson_progress', 'student_id', myId);
    for (final p in progress) {
      if (Fb.toInt(p['course_id']) == Fb.toInt(e['course_id'])) {
        await Fb.col('lesson_progress').doc(p['doc_id'].toString()).delete();
      }
    }
  }

  /// Enrollments in the signed-in teacher's courses (admin: all).
  Future<List<Map<String, dynamic>>> getEnrollmentsForTeacher() async {
    final role = await Fb.myRole();
    List<Map<String, dynamic>> rows;
    if (role == 'admin') {
      rows = await Fb.all('enrollments');
    } else {
      final courses = await Fb.where('courses', 'teacher_id', await Fb.myId());
      final ids = courses.map((c) => c['id']).toList();
      rows = ids.isEmpty ? [] : await Fb.whereIn('enrollments', 'course_id', ids);
    }
    return joinEnrollments(rows);
  }
}

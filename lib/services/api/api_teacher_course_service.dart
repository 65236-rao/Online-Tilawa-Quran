import '../firebase/fb.dart';
import 'api_courses_service.dart';

class ApiTeacherCourseService {
  ApiTeacherCourseService._();

  static final instance = ApiTeacherCourseService._();

  /// Teacher: own courses. Admin: all courses.
  Future<List<Map<String, dynamic>>> getMine() async {
    final role = await Fb.myRole();
    final myId = await Fb.myId();
    List<Map<String, dynamic>> rows;
    if (role == 'admin') {
      rows = await Fb.all('courses');
    } else if (role == 'teacher') {
      rows = await Fb.where('courses', 'teacher_id', myId);
    } else {
      throw Exception('Only teachers and admins can manage courses.');
    }
    rows.sort(Fb.byIdDesc);
    // Live counts so course cards show real numbers.
    final counts = await Future.wait([
      for (final c in rows)
        Future.wait([
          Fb.where('lessons', 'course_id', Fb.toInt(c['id'])),
          Fb.where('enrollments', 'course_id', Fb.toInt(c['id'])),
        ]).catchError((_) => <List<Map<String, dynamic>>>[[], []]),
    ]);
    for (var i = 0; i < rows.length; i++) {
      final enr = counts[i][1];
      rows[i] = {
        ...rows[i],
        'lesson_count': counts[i][0].length,
        'student_count': enr
            .where((e) => e['status'] == 'approved' || e['status'] == 'completed')
            .length,
        'pending_count': enr.where((e) => e['status'] == 'pending').length,
      };
    }
    return ApiCoursesService.withTeacherNames(rows);
  }

  Future<void> create({
    required String title,
    required String description,
    required String level,
    int? teacherId,
  }) async {
    final role = await Fb.myRole();
    if (role != 'teacher' && role != 'admin') {
      throw Exception('Only teachers and admins can create courses.');
    }
    if (title.trim().isEmpty) throw Exception('Course title is required.');
    final owner = role == 'admin' ? teacherId : await Fb.myId();
    await Fb.insert('courses', {
      'teacher_id': owner,
      'title': title.trim(),
      'description': description.trim(),
      'level': level,
      'status': role == 'admin' ? 'published' : 'draft',
    });
    await Fb.log('course_created', 'Created course "${title.trim()}"');
  }

  Future<void> update({
    required int id,
    required String title,
    required String description,
    required String level,
    required String status,
    int? teacherId,
  }) async {
    final role = await Fb.myRole();
    final existing = await Fb.getById('courses', id);
    if (existing == null) throw Exception('Course not found.');
    if (role == 'teacher' &&
        Fb.toInt(existing['teacher_id']) != await Fb.myId()) {
      throw Exception('You can only edit your own courses.');
    }
    if (role != 'teacher' && role != 'admin') {
      throw Exception('Not allowed.');
    }
    await Fb.update('courses', id, {
      'title': title.trim(),
      'description': description.trim(),
      'level': level,
      'status': status,
      if (role == 'admin') 'teacher_id': teacherId ?? existing['teacher_id'],
      'updated_at': Fb.nowIso(),
    });
    await Fb.log('course_updated', 'Updated course "${title.trim()}"');
  }
}

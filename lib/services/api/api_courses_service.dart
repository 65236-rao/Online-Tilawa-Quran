import '../firebase/fb.dart';

class ApiCoursesService {
  ApiCoursesService._();

  static final ApiCoursesService instance = ApiCoursesService._();

  /// Adds teacher_name to course rows.
  static Future<List<Map<String, dynamic>>> withTeacherNames(
    List<Map<String, dynamic>> courses,
  ) async {
    // Guests (not signed in) cannot read accounts; they see the academy name.
    var teachers = <int, Map<String, dynamic>>{};
    try {
      teachers = await Fb.usersById(courses.map((c) => c['teacher_id']));
    } catch (_) {}
    return [
      for (final c in courses)
        {
          ...c,
          'teacher_name':
              teachers[Fb.toInt(c['teacher_id'])]?['full_name'] ?? 'Tilawa Academy',
        },
    ];
  }

  Future<List<Map<String, dynamic>>> getPublishedCourses() async {
    final rows = await Fb.where('courses', 'status', 'published');
    rows.sort(Fb.byIdAsc);
    return withTeacherNames(rows);
  }

  /// Single course (any status) with teacher name, or null.
  Future<Map<String, dynamic>?> getCourse(int id) async {
    final c = await Fb.getById('courses', id);
    if (c == null) return null;
    return (await withTeacherNames([c])).first;
  }

  Future<void> deleteCourse(int id) async {
    await Fb.requireRole(['admin', 'teacher']);
    final c = await Fb.getById('courses', id);
    // Remove the course's content first: the security rules check course
    // ownership, which needs the course document to still exist.
    for (final col in [
      'lessons',
      'enrollments',
      'assignments',
      'quizzes',
      'attendance',
      'lesson_progress',
    ]) {
      await Fb.deleteWhere(col, 'course_id', id);
    }
    await Fb.delete('courses', id);
    await Fb.log('course_deleted', 'Deleted course "${c?['title'] ?? id}"');
  }
}

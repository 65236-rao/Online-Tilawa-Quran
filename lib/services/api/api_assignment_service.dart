import '../firebase/fb.dart';

class ApiAssignmentService {
  ApiAssignmentService._();

  static final ApiAssignmentService instance = ApiAssignmentService._();

  Future<Map<String, dynamic>> createAssignment({
    required int courseId,
    required String title,
    String instructions = '',
    String? dueDate,
  }) async {
    await Fb.requireRole(['teacher', 'admin']);
    if (title.trim().isEmpty) throw Exception('Assignment title is required.');
    final row = await Fb.insert('assignments', {
      'course_id': courseId,
      'teacher_id': await Fb.myId(),
      'title': title.trim(),
      'description': instructions,
      'instructions': instructions,
      'due_date': dueDate,
    });
    // Tell approved students of this course.
    final enr = await Fb.where('enrollments', 'course_id', courseId);
    for (final e in enr.where((e) => e['status'] == 'approved')) {
      await Fb.notify(Fb.toInt(e['student_id']), 'New assignment',
          '"${title.trim()}" has been added to your course.');
    }
    await Fb.log('assignment_created', 'Created assignment "${title.trim()}"');
    return {'success': true, 'message': 'Assignment created.', 'assignment': row};
  }

  Future<List<Map<String, dynamic>>> getForCourse(int courseId) async {
    await Fb.myId();
    final rows = await Fb.where('assignments', 'course_id', courseId);
    rows.sort(Fb.byIdDesc);
    final course = await Fb.getById('courses', courseId);
    return [
      for (final a in rows) {...a, 'course_title': course?['title'] ?? ''},
    ];
  }

  Future<Map<String, dynamic>?> mySubmission(int assignmentId) async {
    final me = await Fb.myId();
    final rows = await Fb.where('submissions', 'assignment_id', assignmentId);
    for (final s in rows) {
      if (Fb.toInt(s['student_id']) == me) return s;
    }
    return null;
  }

  Future<void> submitAssignment({
    required int assignmentId,
    required String submissionText,
    String? fileUrl,
  }) async {
    await Fb.requireRole(['student']);
    final a = await Fb.getById('assignments', assignmentId);
    if (a == null) throw Exception('Assignment not found.');
    final existing = await mySubmission(assignmentId);
    if (existing != null) {
      if (existing['grade'] != null) {
        throw Exception('This assignment is already graded.');
      }
      await Fb.update('submissions', Fb.toInt(existing['id']), {
        'submission_text': submissionText,
        'file_url': fileUrl,
        'submitted_at': Fb.nowIso(),
      });
      return;
    }
    await Fb.insert('submissions', {
      'assignment_id': assignmentId,
      'course_id': a['course_id'],
      'student_id': await Fb.myId(),
      'submission_text': submissionText,
      'file_url': fileUrl,
      'grade': null,
      'feedback': null,
      'submitted_at': Fb.nowIso(),
    });
    await Fb.notify(Fb.toInt(a['teacher_id']), 'New submission',
        'A student submitted "${a['title']}".');
    await Fb.log('assignment_submitted', 'Submitted assignment "${a['title']}"');
  }

  Future<void> gradeSubmission({
    required int submissionId,
    required double grade,
    String feedback = '',
  }) async {
    await Fb.requireRole(['teacher', 'admin']);
    final s = await Fb.getById('submissions', submissionId);
    if (s == null) throw Exception('Submission not found.');
    if (grade < 0 || grade > 100) throw Exception('Grade must be 0 to 100.');
    await Fb.update('submissions', submissionId, {
      'grade': grade,
      'feedback': feedback,
      'graded_by': await Fb.myId(),
      'graded_at': Fb.nowIso(),
    });
    final a = await Fb.getById('assignments', Fb.toInt(s['assignment_id']));
    await Fb.notify(Fb.toInt(s['student_id']), 'Assignment graded',
        '"${a?['title'] ?? 'Your assignment'}" was graded: ${grade.toStringAsFixed(0)}/100.');
  }

  Future<List<Map<String, dynamic>>> getSubmissions(int assignmentId) async {
    await Fb.requireRole(['teacher', 'admin']);
    final rows = await Fb.where('submissions', 'assignment_id', assignmentId);
    final users = await Fb.usersById(rows.map((s) => s['student_id']));
    rows.sort(Fb.byIdDesc);
    return [
      for (final s in rows)
        {
          ...s,
          'student_name': users[Fb.toInt(s['student_id'])]?['full_name'] ?? 'Student',
          'student_email': users[Fb.toInt(s['student_id'])]?['email'] ?? '',
        },
    ];
  }
}

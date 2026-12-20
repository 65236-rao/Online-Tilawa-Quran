import '../firebase/fb.dart';

/// Lesson progress, stored in Firestore `lesson_progress/{studentId}_{lessonId}`.
class ApiProgressService {
  static final ApiProgressService _instance = ApiProgressService._internal();
  factory ApiProgressService() => _instance;
  ApiProgressService._internal();

  static const _valid = ['not_started', 'in_progress', 'completed'];

  static int _byOrder(Map<String, dynamic> a, Map<String, dynamic> b) {
    final o = Fb.toInt(a['lesson_order']).compareTo(Fb.toInt(b['lesson_order']));
    return o != 0 ? o : Fb.byIdAsc(a, b);
  }

  double _pct(int done, int total) =>
      total > 0 ? (done / total * 10000).round() / 100 : 0;

  Future<List<Map<String, dynamic>>> _lessons(int courseId) async {
    final rows = await Fb.where('lessons', 'course_id', courseId);
    rows.sort(_byOrder);
    return rows;
  }

  /// Lessons of one course merged with one student's statuses.
  Future<Map<String, dynamic>> _courseFor(
    int studentId,
    Map<String, dynamic> course,
    List<Map<String, dynamic>> myProgress,
  ) async {
    final courseId = Fb.toInt(course['id']);
    final lessons = await _lessons(courseId);
    final status = {
      for (final p in myProgress)
        if (Fb.toInt(p['course_id']) == courseId)
          Fb.toInt(p['lesson_id']): p,
    };
    final merged = [
      for (final l in lessons)
        {
          ...l,
          'lesson_id': l['id'],
          'course_title': course['title'],
          'status': status[Fb.toInt(l['id'])]?['status'] ?? 'not_started',
          'updated_at': status[Fb.toInt(l['id'])]?['updated_at'],
        },
    ];
    final done = merged.where((l) => l['status'] == 'completed').length;
    final inProg = merged.where((l) => l['status'] == 'in_progress').length;
    final next = merged.cast<Map<String, dynamic>?>().firstWhere(
          (l) => l!['status'] != 'completed',
          orElse: () => null,
        );
    final pct = _pct(done, merged.length);
    return {
      'course_id': courseId,
      'course_title': course['title'],
      'title': course['title'],
      'description': course['description'] ?? '',
      'level': course['level'] ?? '',
      'course_status': course['status'],
      'teacher_id': course['teacher_id'],
      'total_lessons': merged.length,
      'completed_lessons': done,
      'in_progress_lessons': inProg,
      'not_started_lessons': merged.length - done - inProg,
      'remaining_lessons': merged.length - done,
      'completion_percentage': pct,
      'progress': pct / 100,
      'is_complete': merged.isNotEmpty && done >= merged.length,
      'next_lesson': next,
      'lessons': merged,
    };
  }

  Future<Map<String, dynamic>> updateProgress({
    required int lessonId,
    required String status,
  }) async {
    if (!_valid.contains(status)) throw Exception('Invalid status.');
    await Fb.requireRole(['student']);
    final me = await Fb.myId();
    final lesson = await Fb.getById('lessons', lessonId);
    if (lesson == null) throw Exception('Lesson not found.');
    final courseId = Fb.toInt(lesson['course_id']);

    final enr = (await Fb.where('enrollments', 'student_id', me)).where(
      (e) => Fb.toInt(e['course_id']) == courseId && e['status'] == 'approved',
    );
    if (enr.isEmpty) {
      throw Exception('You are not enrolled in this course.');
    }

    final docId = '${me}_$lessonId';
    final ref = Fb.col('lesson_progress').doc(docId);
    final prev = (await ref.get()).data();
    final now = Fb.nowIso();
    final row = {
      'doc_id': docId,
      'student_id': me,
      'lesson_id': lessonId,
      'course_id': courseId,
      'status': status,
      'started_at': prev?['started_at'] ?? (status == 'not_started' ? null : now),
      'completed_at': status == 'completed' ? now : null,
      'updated_at': now,
    };
    await ref.set(row);
    if (status == 'completed') {
      await Fb.log('lesson_completed', 'Completed lesson "${lesson['title']}"');
    }
    return {
      'success': true,
      'message': 'Lesson progress updated.',
      'progress': row,
    };
  }

  Future<Map<String, dynamic>> getMyProgress() async {
    final me = await Fb.myId();
    final enr = (await Fb.where('enrollments', 'student_id', me))
        .where((e) => e['status'] == 'approved' || e['status'] == 'completed')
        .toList();
    final courses = await Fb.coursesById(enr.map((e) => e['course_id']));
    final myProgress = await Fb.where('lesson_progress', 'student_id', me);
    final out = <Map<String, dynamic>>[];
    for (final e in enr) {
      final c = courses[Fb.toInt(e['course_id'])];
      if (c == null) continue;
      out.add({
        ...await _courseFor(me, c, myProgress),
        'enrollment_id': e['id'],
      });
    }
    out.sort((a, b) => Fb.toInt(a['course_id']).compareTo(Fb.toInt(b['course_id'])));
    final totalLessons = out.fold<int>(0, (s, c) => s + Fb.toInt(c['total_lessons']));
    final doneLessons = out.fold<int>(0, (s, c) => s + Fb.toInt(c['completed_lessons']));
    return {
      'success': true,
      'student_id': me,
      'course_count': out.length,
      'total_courses': out.length,
      'completed_courses': out.where((c) => c['is_complete'] == true).length,
      'total_lessons': totalLessons,
      'completed_lessons': doneLessons,
      'courses': out,
      'overall': {
        'total_lessons': totalLessons,
        'completed_lessons': doneLessons,
        'remaining_lessons': totalLessons - doneLessons,
      },
    };
  }

  Future<Map<String, dynamic>> getCourseProgress(int courseId) async {
    final me = await Fb.myId();
    final course = await Fb.getById('courses', courseId);
    if (course == null) throw Exception('Course not found.');
    final myProgress = await Fb.where('lesson_progress', 'student_id', me);
    return {'success': true, ...await _courseFor(me, course, myProgress)};
  }

  Future<Map<String, dynamic>> getTeacherCourseProgress(int courseId) async {
    await Fb.requireRole(['teacher', 'admin']);
    final course = await Fb.getById('courses', courseId);
    if (course == null) throw Exception('Course not found.');
    final lessons = await _lessons(courseId);
    final total = lessons.length;
    final enr = await Fb.where('enrollments', 'course_id', courseId);
    final progress = await Fb.where('lesson_progress', 'course_id', courseId);
    final users = await Fb.usersById(enr.map((e) => e['student_id']));

    final students = <Map<String, dynamic>>[];
    var sumPct = 0.0;
    for (final e in enr) {
      final sid = Fb.toInt(e['student_id']);
      final mine = progress.where((p) => Fb.toInt(p['student_id']) == sid);
      final done = mine.where((p) => p['status'] == 'completed').length;
      final started = mine.where((p) => p['status'] == 'in_progress').length;
      final last = mine
          .map((p) => (p['updated_at'] ?? '').toString())
          .fold<String>('', (a, b) => b.compareTo(a) > 0 ? b : a);
      final pct = _pct(done, total);
      if (e['status'] == 'approved') sumPct += pct;
      final u = users[sid] ?? const {};
      students.add({
        'student_id': sid,
        'enrollment_id': e['id'],
        'name': u['full_name'] ?? 'Student',
        'student_name': u['full_name'] ?? 'Student',
        'email': u['email'] ?? '',
        'student_email': u['email'] ?? '',
        'enrollment_status': e['status'],
        'total_lessons': total,
        'completed_lessons': done,
        'in_progress_lessons': started,
        'remaining_lessons': total - done,
        'completion_percentage': pct,
        'progress': pct / 100,
        'last_activity': last.isEmpty ? null : last,
      });
    }
    final approved = students.where((s) => s['enrollment_status'] == 'approved').length;
    return {
      'success': true,
      'course': course,
      'course_id': courseId,
      'course_title': course['title'],
      'total_lessons': total,
      'student_count': students.length,
      'total_students': students.length,
      'enrolled_students': approved,
      'average_completion_percentage':
          approved > 0 ? (sumPct / approved * 100).round() / 100 : 0,
      'students': students,
    };
  }

  Future<Map<String, dynamic>> getAdminOverview() async {
    await Fb.requireRole(['admin']);
    final progress = await Fb.all('lesson_progress');
    final courses = await Fb.all('courses');
    final lessons = await Fb.all('lessons');
    final enrollments = await Fb.all('enrollments');
    final users = await Fb.usersById(progress.map((p) => p['student_id']));
    final lessonById = {for (final l in lessons) Fb.toInt(l['id']): l};
    final courseById = {for (final c in courses) Fb.toInt(c['id']): c};

    final courseRows = <Map<String, dynamic>>[];
    for (final c in courses) {
      final cid = Fb.toInt(c['id']);
      final total = lessons.where((l) => Fb.toInt(l['course_id']) == cid).length;
      final enrolled = enrollments
          .where((e) => Fb.toInt(e['course_id']) == cid && e['status'] == 'approved')
          .length;
      final cp = progress.where((p) => Fb.toInt(p['course_id']) == cid);
      final done = cp.where((p) => p['status'] == 'completed').length;
      final inProg = cp.where((p) => p['status'] == 'in_progress').length;
      final possible = total * enrolled;
      courseRows.add({
        'course_id': cid,
        'course_title': c['title'],
        'title': c['title'],
        'course_status': c['status'],
        'total_lessons': total,
        'enrolled_students': enrolled,
        'total_completed_lessons': done,
        'total_in_progress_lessons': inProg,
        'completion_percentage': _pct(done, possible),
      });
    }

    final byStudent = <int, List<Map<String, dynamic>>>{};
    for (final p in progress) {
      byStudent.putIfAbsent(Fb.toInt(p['student_id']), () => []).add(p);
    }
    final studentRows = [
      for (final entry in byStudent.entries)
        {
          'student_id': entry.key,
          'student_name': users[entry.key]?['full_name'] ?? 'Student',
          'student_email': users[entry.key]?['email'] ?? '',
          'completed_lessons':
              entry.value.where((p) => p['status'] == 'completed').length,
          'in_progress_lessons':
              entry.value.where((p) => p['status'] == 'in_progress').length,
          'courses_touched':
              entry.value.map((p) => Fb.toInt(p['course_id'])).toSet().length,
        },
    ];

    final completed = progress.where((p) => p['status'] == 'completed').toList()
      ..sort((a, b) => '${b['completed_at']}'.compareTo('${a['completed_at']}'));
    final recent = [
      for (final p in completed.take(20))
        {
          'lesson_title': lessonById[Fb.toInt(p['lesson_id'])]?['title'] ?? 'Lesson',
          'course_title': courseById[Fb.toInt(p['course_id'])]?['title'] ?? '',
          'student_name': users[Fb.toInt(p['student_id'])]?['full_name'] ?? 'Student',
          'completed_at': p['completed_at'],
        },
    ];

    return {
      'success': true,
      'overview': {
        'total_completed': completed.length,
        'total_in_progress':
            progress.where((p) => p['status'] == 'in_progress').length,
        'total_progress_records': progress.length,
        'total_students_with_progress': byStudent.length,
        'total_courses_with_progress':
            progress.map((p) => Fb.toInt(p['course_id'])).toSet().length,
      },
      'courses': courseRows,
      'students': studentRows,
      'recent_activity': recent,
    };
  }

  /// Next lesson the student has not completed, as a full lesson map.
  Future<Map<String, dynamic>> getNextLesson(int courseId) async {
    final data = await getCourseProgress(courseId);
    return {'success': true, 'lesson': data['next_lesson']};
  }

  Future<Map<String, dynamic>> markLessonInProgress(int lessonId) =>
      updateProgress(lessonId: lessonId, status: 'in_progress');

  Future<Map<String, dynamic>> markLessonCompleted(int lessonId) =>
      updateProgress(lessonId: lessonId, status: 'completed');

  Future<Map<String, dynamic>> markLessonNotStarted(int lessonId) =>
      updateProgress(lessonId: lessonId, status: 'not_started');
}

final apiProgressService = ApiProgressService();

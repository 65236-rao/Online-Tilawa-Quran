import '../firebase/fb.dart';
import 'api_enrollment_service.dart';

class ApiQuizService {
  ApiQuizService._();

  static final ApiQuizService instance = ApiQuizService._();

  Future<List<Map<String, dynamic>>> getForCourse(int courseId) async {
    await Fb.myId();
    final rows = await Fb.where('quizzes', 'course_id', courseId);
    rows.sort(Fb.byIdDesc);
    return rows;
  }

  Future<List<Map<String, dynamic>>> forCourses(List<int> courseIds) async {
    if (courseIds.isEmpty) return [];
    final rows = await Fb.whereIn('quizzes', 'course_id', courseIds);
    rows.sort(Fb.byIdDesc);
    return rows;
  }

  Future<Map<String, dynamic>> createQuiz({
    required int courseId,
    required String title,
    String description = '',
    List<Map<String, dynamic>> questions = const [],
  }) async {
    await Fb.requireRole(['teacher', 'admin']);
    if (title.trim().isEmpty) throw Exception('Quiz title is required.');
    if (questions.isEmpty) throw Exception('Add at least one question.');
    final row = await Fb.insert('quizzes', {
      'course_id': courseId,
      'teacher_id': await Fb.myId(),
      'title': title.trim(),
      'description': description,
      'questions': questions,
    });
    await Fb.log('quiz_created', 'Created quiz "${title.trim()}"');
    return {'success': true, 'message': 'Quiz created.', 'quiz': row};
  }

  Future<Map<String, dynamic>> saveAttempt({
    required int quizId,
    required List<dynamic> answers,
  }) async {
    await Fb.requireRole(['student']);
    final quiz = await Fb.getById('quizzes', quizId);
    if (quiz == null) throw Exception('Quiz not found.');
    final questions = (quiz['questions'] as List?) ?? const [];

    var score = 0.0;
    final results = <Map<String, dynamic>>[];
    for (var i = 0; i < questions.length; i++) {
      final q = (questions[i] as Map?) ?? const {};
      final correctIdx = Fb.toInt(q['answerIndex']);
      final picked = i < answers.length && answers[i] is num
          ? (answers[i] as num).toInt()
          : null;
      final ok = picked != null && picked == correctIdx;
      if (ok) score += 1;
      results.add({
        'question_index': i,
        'question': (q['text'] ?? '').toString(),
        'options': q['options'] ?? const [],
        'your_answer': picked,
        'correct_index': correctIdx,
        'correct': ok,
        'is_correct': ok,
      });
    }
    final total = questions.length.toDouble();
    final row = await Fb.insert('quiz_attempts', {
      'quiz_id': quizId,
      'course_id': quiz['course_id'],
      'student_id': await Fb.myId(),
      'score': score,
      'total_marks': total,
      'answers': answers,
      'attempted_at': Fb.nowIso(),
    });
    await Fb.log('quiz_attempt',
        'Attempted quiz "${quiz['title']}" (${score.toInt()}/${total.toInt()})');
    return {
      'success': true,
      'message': 'Attempt saved.',
      'attempt_id': row['id'],
      'score': score,
      'total_marks': total,
      'results': results,
    };
  }

  Future<Map<String, dynamic>> getQuiz(int quizId) async {
    final q = await Fb.getById('quizzes', quizId);
    if (q == null) throw Exception('Unable to load quiz.');
    return q;
  }

  /// Teacher/admin: all attempts. Student: own attempts.
  Future<List<Map<String, dynamic>>> getAttempts(int quizId,
      {bool myAttempts = true}) async {
    var rows = await Fb.where('quiz_attempts', 'quiz_id', quizId);
    if (await Fb.myRole() == 'student') {
      final me = await Fb.myId();
      rows = rows.where((a) => Fb.toInt(a['student_id']) == me).toList();
    }
    final users = await Fb.usersById(rows.map((a) => a['student_id']));
    rows.sort(Fb.byIdDesc);
    return [
      for (final a in rows)
        {
          ...a,
          'student_name': users[Fb.toInt(a['student_id'])]?['full_name'] ?? 'Student',
          'student_email': users[Fb.toInt(a['student_id'])]?['email'] ?? '',
        },
    ];
  }

  /// Best attempt per quiz for the signed-in student, keyed by quiz id.
  Future<Map<String, Map<String, dynamic>>> myAttemptsMap() async {
    await ApiEnrollmentService.instance.getMyEnrollments(); // ensures login
    final rows = await Fb.where('quiz_attempts', 'student_id', await Fb.myId());
    final result = <String, Map<String, dynamic>>{};
    for (final a in rows) {
      final key = '${a['quiz_id']}';
      final prev = result[key];
      final s = (a['score'] as num?)?.toDouble() ?? 0;
      final ps = (prev?['score'] as num?)?.toDouble() ?? -1;
      if (prev == null || s > ps) result[key] = a;
    }
    return result;
  }

  Future<void> deleteQuiz(int quizId) async {
    await Fb.requireRole(['teacher', 'admin']);
    await Fb.delete('quizzes', quizId);
    await Fb.deleteWhere('quiz_attempts', 'quiz_id', quizId);
  }
}

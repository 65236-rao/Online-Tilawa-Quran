import '../firebase/fb.dart';
import 'api_assignment_service.dart';

/// Quiz and assignment results, built from Firestore data.
class ApiResultService {
  static final ApiResultService _instance = ApiResultService._internal();
  factory ApiResultService() => _instance;
  ApiResultService._internal();

  Map<String, dynamic> _summary(List<Map<String, dynamic>> results) {
    final graded = results.where((r) => r['status'] == 'graded').toList();
    double pctSum = 0;
    var pctCount = 0;
    for (final r in graded) {
      final total = (r['total_marks'] as num?)?.toDouble() ?? 0;
      if (total > 0) {
        pctSum += ((r['score'] as num?)?.toDouble() ?? 0) / total * 100;
        pctCount++;
      }
    }
    return {
      'total_assessments': results.length,
      'total_results': results.length,
      'graded': graded.length,
      'pending': results.length - graded.length,
      'average_percentage':
          pctCount > 0 ? (pctSum / pctCount * 10).round() / 10 : null,
    };
  }

  Future<List<Map<String, dynamic>>> _build({
    required List<Map<String, dynamic>> attempts,
    required List<Map<String, dynamic>> submissions,
  }) async {
    final quizzes = attempts.isEmpty
        ? <Map<String, dynamic>>[]
        : await Fb.whereIn('quizzes', 'id', attempts.map((a) => a['quiz_id']).toList());
    final assignments = submissions.isEmpty
        ? <Map<String, dynamic>>[]
        : await Fb.whereIn(
            'assignments', 'id', submissions.map((s) => s['assignment_id']).toList());
    final quizById = {for (final q in quizzes) Fb.toInt(q['id']): q};
    final asgById = {for (final a in assignments) Fb.toInt(a['id']): a};
    final courses = await Fb.coursesById([
      ...quizzes.map((q) => q['course_id']),
      ...assignments.map((a) => a['course_id']),
    ]);
    final users = await Fb.usersById([
      ...attempts.map((a) => a['student_id']),
      ...submissions.map((s) => s['student_id']),
    ]);

    final out = <Map<String, dynamic>>[];
    for (final a in attempts) {
      final q = quizById[Fb.toInt(a['quiz_id'])] ?? const {};
      final cid = Fb.toInt(q['course_id'] ?? a['course_id']);
      out.add({
        'id': a['id'],
        'type': 'quiz',
        'status': 'graded',
        'course_id': cid,
        'course_title': courses[cid]?['title'] ?? '',
        'assessment_title': q['title'] ?? 'Quiz',
        'student_id': a['student_id'],
        'student_name': users[Fb.toInt(a['student_id'])]?['full_name'] ?? 'Student',
        'score': a['score'],
        'total_marks': a['total_marks'],
        'submitted_at': a['attempted_at'] ?? a['created_at'],
        'graded_at': a['attempted_at'] ?? a['created_at'],
        'feedback': null,
      });
    }
    for (final s in submissions) {
      final asg = asgById[Fb.toInt(s['assignment_id'])] ?? const {};
      final cid = Fb.toInt(asg['course_id'] ?? s['course_id']);
      final graded = s['grade'] != null;
      out.add({
        'id': s['id'],
        'type': 'assignment',
        'status': graded ? 'graded' : 'pending',
        'course_id': cid,
        'course_title': courses[cid]?['title'] ?? '',
        'assessment_title': asg['title'] ?? 'Assignment',
        'student_id': s['student_id'],
        'student_name': users[Fb.toInt(s['student_id'])]?['full_name'] ?? 'Student',
        'score': s['grade'],
        'total_marks': 100,
        'submitted_at': s['submitted_at'],
        'graded_at': s['graded_at'],
        'feedback': s['feedback'],
        'submission_text': s['submission_text'],
      });
    }
    out.sort((a, b) => '${b['submitted_at']}'.compareTo('${a['submitted_at']}'));
    return out;
  }

  Future<Map<String, dynamic>> getMyResults() async {
    final me = await Fb.myId();
    final results = await _build(
      attempts: await Fb.where('quiz_attempts', 'student_id', me),
      submissions: await Fb.where('submissions', 'student_id', me),
    );
    return {'success': true, 'results': results, 'summary': _summary(results)};
  }

  Future<Map<String, dynamic>> getQuizAttemptDetail(int attemptId) async {
    final a = await Fb.getById('quiz_attempts', attemptId);
    if (a == null) throw Exception('Attempt not found.');
    final q = await Fb.getById('quizzes', Fb.toInt(a['quiz_id'])) ?? const {};
    final course = await Fb.getById('courses', Fb.toInt(q['course_id']));
    final questions = (q['questions'] as List?) ?? const [];
    final answers = (a['answers'] as List?) ?? const [];
    final review = <Map<String, dynamic>>[];
    for (var i = 0; i < questions.length; i++) {
      final qq = (questions[i] as Map?) ?? const {};
      final correct = Fb.toInt(qq['answerIndex']);
      final mine = i < answers.length && answers[i] is num
          ? (answers[i] as num).toInt()
          : null;
      review.add({
        'question_index': i,
        'question': qq['text'] ?? '',
        'options': qq['options'] ?? const [],
        'your_answer': mine,
        'correct_index': correct,
        'is_correct': mine == correct,
      });
    }
    return {
      'success': true,
      'attempt': {
        ...a,
        'quiz_title': q['title'] ?? 'Quiz',
        'course_title': course?['title'] ?? '',
      },
      'review': review,
    };
  }

  Future<Map<String, dynamic>> getTeacherResults({
    int? courseId,
    String? type,
    String? query,
  }) async {
    await Fb.requireRole(['teacher', 'admin']);
    final role = await Fb.myRole();
    var courses = role == 'admin'
        ? await Fb.all('courses')
        : await Fb.where('courses', 'teacher_id', await Fb.myId());
    courses.sort(Fb.byIdAsc);
    final ids = [
      for (final c in courses)
        if (courseId == null || courseId <= 0 || Fb.toInt(c['id']) == courseId) c['id'],
    ];

    var attempts = <Map<String, dynamic>>[];
    var submissions = <Map<String, dynamic>>[];
    if (ids.isNotEmpty) {
      if (type != 'assignment') {
        final quizzes = await Fb.whereIn('quizzes', 'course_id', ids);
        if (quizzes.isNotEmpty) {
          attempts = await Fb.whereIn(
              'quiz_attempts', 'quiz_id', quizzes.map((q) => q['id']).toList());
        }
      }
      if (type != 'quiz') {
        final asg = await Fb.whereIn('assignments', 'course_id', ids);
        if (asg.isNotEmpty) {
          submissions = await Fb.whereIn(
              'submissions', 'assignment_id', asg.map((a) => a['id']).toList());
        }
      }
    }
    var results = await _build(attempts: attempts, submissions: submissions);
    final q = (query ?? '').trim().toLowerCase();
    if (q.isNotEmpty) {
      results = results
          .where((r) =>
              '${r['student_name']} ${r['assessment_title']} ${r['course_title']}'
                  .toLowerCase()
                  .contains(q))
          .toList();
    }
    return {
      'success': true,
      'results': results,
      'courses': [
        for (final c in courses) {'id': c['id'], 'title': c['title']},
      ],
      'summary': _summary(results),
    };
  }

  Future<Map<String, dynamic>> gradeSubmission(
      int submissionId, double grade, String feedback) async {
    await ApiAssignmentService.instance.gradeSubmission(
      submissionId: submissionId,
      grade: grade,
      feedback: feedback,
    );
    return {'success': true, 'message': 'Submission graded.'};
  }
}

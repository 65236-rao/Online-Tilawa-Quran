import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_quiz_service.dart';

class _Question {
  final String text;
  final List<String> options;
  final int answerIndex;
  _Question(this.text, this.options, this.answerIndex);

  static List<_Question> fromQuiz(Map<String, dynamic> quiz) {
    final raw = quiz['questions'];
    if (raw is! List) return [];
    final out = <_Question>[];
    for (final q in raw) {
      if (q is! Map) continue;
      final opts = [
        for (final o in (q['options'] as List? ?? [])) o.toString(),
      ];
      if (opts.length < 2) continue;
      out.add(
        _Question(
          (q['text'] ?? '').toString(),
          opts,
          ((q['answerIndex'] as num?)?.toInt() ?? 0)
              .clamp(0, opts.length - 1)
              .toInt(),
        ),
      );
    }
    return out;
  }
}

/// Student: quizzes of the courses I am enrolled in, with my best score.
class StudentQuizzesScreen extends StatefulWidget {
  const StudentQuizzesScreen({super.key});

  @override
  State<StudentQuizzesScreen> createState() => _StudentQuizzesScreenState();
}

class _StudentQuizzesScreenState extends State<StudentQuizzesScreen> {
  bool _loading = true;
  String? _message;
  List<Map<String, dynamic>> _quizzes = [];
  Map<String, Map<String, dynamic>> _attempts = {};
  Map<String, String> _courseTitles = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
      final approved = enrollments.where(
        (e) =>
            ['approved', 'enrolled', 'in_progress', 'completed']
                .contains(e['status']) ||
            e['status'] == null,
      );
      final courseIds = [for (final e in approved) e['course_id']]
          .whereType<int>()
          .toSet()
          .toList();

      if (courseIds.isEmpty) {
        setState(() {
          _loading = false;
          _quizzes = [];
          _message = 'Enroll in a course to unlock its quizzes.';
        });
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('api_token');
      if (token == null || token.isEmpty) {
        setState(() {
          _loading = false;
          _message = 'Please sign in to see quizzes.';
        });
        return;
      }

      // Load course titles
      for (final cid in courseIds) {
        try {
          final response = await http
              .get(
                Uri.parse('${ApiConfig.baseUrl}/api/courses/$cid'),
                headers: {'Authorization': 'Bearer $token'},
              )
              .timeout(const Duration(seconds: 15));
          final data = jsonDecode(response.body);
          if (response.statusCode == 200 && data['success'] == true) {
            _courseTitles[cid.toString()] = (data['course']['title'] ?? '');
          }
        } catch (_) {}
      }

      // Load quizzes for all enrolled courses
      final quizzes = await ApiQuizService.instance.forCourses(courseIds);

      // Load attempts for each quiz
      final attemptsMap = <String, Map<String, dynamic>>{};
      final userId = prefs.getString('api_user_id') ?? '';
      for (final q in quizzes) {
        final quizId = q['id'];
        if (quizId == null) continue;
        try {
          final attempts = await ApiQuizService.instance.getAttempts(quizId);
          final mine = attempts
              .where((a) => a['student_id'].toString() == userId)
              .toList();
          if (mine.isNotEmpty) {
            mine.sort((a, b) {
              final sa = (a['score'] as num?)?.toDouble() ?? 0;
              final sb = (b['score'] as num?)?.toDouble() ?? 0;
              return sb.compareTo(sa);
            });
            attemptsMap[quizId.toString()] = mine.first;
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _quizzes = quizzes;
        _attempts = attemptsMap;
        _loading = false;
        _message = quizzes.isEmpty
            ? 'No quizzes yet. Check back soon.'
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Could not load quizzes. Pull down to try again.';
      });
    }
  }

  Future<void> _open(Map<String, dynamic> quiz) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => QuizPlayScreen(quiz: quiz)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Quizzes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: _message != null
                    ? ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(_message!, textAlign: TextAlign.center),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _quizzes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final q = _quizzes[i];
                          final n = _Question.fromQuiz(q).length;
                          final at = _attempts[q['id'].toString()];
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.quiz_outlined),
                              title: Text(
                                (q['title'] ?? '').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${_courseTitles[q['course_id'].toString()] ?? ''}'
                                '${_courseTitles[q['course_id'].toString()] == null ? '' : ' • '}'
                                '$n questions',
                              ),
                              trailing: at == null
                                  ? const Text('Not taken')
                                  : Text(
                                      'Best ${at['score']}/${at['total_marks']}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                              onTap: n == 0 ? null : () => _open(q),
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

/// Takes one quiz: one question at a time, then shows the score + review.
class QuizPlayScreen extends StatefulWidget {
  final Map<String, dynamic> quiz;
  const QuizPlayScreen({super.key, required this.quiz});

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  late final List<_Question> _questions = _Question.fromQuiz(widget.quiz);
  late List<int?> _picked = List<int?>.filled(_questions.length, null);
  int _index = 0;
  bool _finished = false;
  bool _saveFailed = false;

  int get _score {
    var s = 0;
    for (var i = 0; i < _questions.length; i++) {
      if (_picked[i] == _questions[i].answerIndex) s++;
    }
    return s;
  }

  Future<void> _finish() async {
    setState(() => _finished = true);
    try {
      await ApiQuizService.instance.saveAttempt(
        quizId: (widget.quiz['id'] as int),
        score: _score.toDouble(),
        totalMarks: _questions.length.toDouble(),
        answers: _picked,
      );
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    }
  }

  void _retry() {
    setState(() {
      _picked = List<int?>.filled(_questions.length, null);
      _index = 0;
      _finished = false;
      _saveFailed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.quiz['title'] ?? 'Quiz').toString();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(title),
      ),
      body: SafeArea(child: _finished ? _result(context) : _question(context)),
    );
  }

  Widget _question(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = _questions[_index];
    final last = _index == _questions.length - 1;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LinearProgressIndicator(value: (_index + 1) / _questions.length),
        const SizedBox(height: 8),
        Text(
          'Question ${_index + 1} of ${_questions.length}',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 12),
        Text(
          q.text,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < q.options.length; i++)
          Card(
            color: _picked[_index] == i ? scheme.primaryContainer : null,
            child: ListTile(
              leading: Icon(
                _picked[_index] == i
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(q.options[i]),
              onTap: () => setState(() => _picked[_index] = i),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (_index > 0)
              OutlinedButton(
                onPressed: () => setState(() => _index--),
                child: const Text('Back'),
              ),
            const Spacer(),
            FilledButton(
              onPressed: _picked[_index] == null
                  ? null
                  : last
                  ? _finish
                  : () => setState(() => _index++),
              child: Text(last ? 'Finish' : 'Next'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  '$_score / ${_questions.length}',
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  _score == _questions.length
                      ? 'Perfect! MashaAllah.'
                      : 'Well done. Review the answers below.',
                ),
                if (_saveFailed) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Your score could not be saved.',
                    style: TextStyle(color: scheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _questions.length; i++) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}. ${_questions[i].text}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your answer: ${_questions[i].options[_picked[i] ?? 0]}',
                    style: TextStyle(
                      color: _picked[i] == _questions[i].answerIndex
                          ? scheme.primary
                          : scheme.error,
                    ),
                  ),
                  if (_picked[i] != _questions[i].answerIndex)
                    Text(
                      'Correct: ${_questions[i].options[_questions[i].answerIndex]}',
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton(onPressed: _retry, child: const Text('Try again')),
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ],
    );
  }
}

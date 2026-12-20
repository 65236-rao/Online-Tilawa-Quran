
import 'package:flutter/material.dart';
import '../../services/firebase/fb.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_quiz_service.dart';
import '../../services/api/api_courses_service.dart';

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
          final course = await ApiCoursesService.instance.getCourse(cid);
          if (course != null) {
            _courseTitles[cid.toString()] = (course['title'] ?? '').toString();
          }
        } catch (_) {}
      }

      // Load quizzes for all enrolled courses, then fetch each quiz's
      // detail (the list endpoint omits questions for students).
      final quizzes = await ApiQuizService.instance.forCourses(courseIds);
      final detailedQuizzes = <Map<String, dynamic>>[];
      for (final q in quizzes) {
        final quizId = q['id'];
        if (quizId is int) {
          try {
            detailedQuizzes.add(await ApiQuizService.instance.getQuiz(quizId));
            continue;
          } catch (_) {}
        }
        detailedQuizzes.add(q);
      }

      // Load attempts for each quiz
      final attemptsMap = <String, Map<String, dynamic>>{};
      final userId = prefs.getString('api_user_id') ?? '';
      for (final q in detailedQuizzes) {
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
        _quizzes = detailedQuizzes;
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
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final q = _quizzes[i];
                          final n = _Question.fromQuiz(q).length;
                          final at = _attempts[q['id'].toString()];
                          final sub =
                              '${_courseTitles[q['course_id'].toString()] ?? ''}'
                              '${_courseTitles[q['course_id'].toString()] == null ? '' : ' • '}'
                              '$n questions';
                          Widget chip;
                          if (at == null) {
                            chip = const TChip(
                              'Not taken',
                              background: AppColors.border,
                              color: AppColors.ink,
                            );
                          } else {
                            final total = Fb.toInt(at['total_marks']);
                            final pct = total > 0
                                ? (Fb.toInt(at['score']) / total * 100).round()
                                : 0;
                            chip = pct < 50
                                ? TChip.danger('$pct%')
                                : TChip('$pct%');
                          }
                          return TCard(
                            padding: const EdgeInsets.all(12),
                            onTap: n == 0 ? null : () => _open(q),
                            child: Row(
                              children: [
                                const TIconBox(Icons.help_outline_rounded),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (q['title'] ?? '').toString(),
                                        style: const TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        sub,
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                chip,
                              ],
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
  double? _serverScore;
  double? _serverTotal;
  List<Map<String, dynamic>> _results = [];

  double? get _displayScore => _serverScore;
  double get _displayTotal =>
      _serverTotal ?? _questions.length.toDouble();

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Map<String, dynamic>? _resultFor(int questionIndex) {
    for (final r in _results) {
      if ((r['question_index'] as num?)?.toInt() == questionIndex) return r;
    }
    return null;
  }

  Future<void> _finish() async {
    setState(() => _finished = true);
    try {
      final res = await ApiQuizService.instance.saveAttempt(
        quizId: (widget.quiz['id'] as int),
        answers: _picked,
      );
      if (!mounted) return;
      final rawResults = res['results'];
      setState(() {
        _serverScore = (res['score'] as num?)?.toDouble();
        _serverTotal = (res['total_marks'] as num?)?.toDouble();
        _results = rawResults is List
            ? rawResults
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
      });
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
      _serverScore = null;
      _serverTotal = null;
      _results = [];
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
                  _displayScore == null
                      ? '— / ${_fmt(_displayTotal)}'
                      : '${_fmt(_displayScore!)} / ${_fmt(_displayTotal)}',
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  _displayScore != null && _displayScore == _displayTotal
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
          Builder(builder: (context) {
            final r = _resultFor(i);
            final q = _questions[i];
            final yourIdx = r != null
                ? (r['your_answer'] as num?)?.toInt()
                : _picked[i];
            final correctIdx = r != null
                ? (r['correct_index'] as num?)?.toInt()
                : q.answerIndex;
            final isCorrect = r != null
                ? r['correct'] == true
                : _picked[i] == q.answerIndex;
            final scheme = Theme.of(context).colorScheme;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. ${q.text}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      yourIdx == null
                          ? 'Your answer: No answer'
                          : 'Your answer: ${q.options[yourIdx.clamp(0, q.options.length - 1)]}',
                      style: TextStyle(
                        color: isCorrect ? scheme.primary : scheme.error,
                      ),
                    ),
                    if (!isCorrect && correctIdx != null)
                      Text(
                        'Correct: ${q.options[correctIdx.clamp(0, q.options.length - 1)]}',
                      ),
                  ],
                ),
              ),
            );
          }),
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

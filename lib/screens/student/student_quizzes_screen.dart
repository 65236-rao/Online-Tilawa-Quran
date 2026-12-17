import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';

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
    if (!backendReady || Backend.instance.uid == null) {
      setState(() {
        _loading = false;
        _message = 'Please sign in from the Profile tab to take quizzes.';
      });
      return;
    }
    try {
      final enrollments = await Backend.instance.enrollments.watchMine().first;
      final approved = enrollments.where(
        (e) =>
            [
              'approved',
              'enrolled',
              'in_progress',
              'completed',
            ].contains(e['status']) ||
            e['status'] == null,
      );
      final ids = {for (final e in approved) e['courseId'].toString()};
      final courses = await Backend.instance.courses.watchPublished().first;
      _courseTitles = {
        for (final c in courses)
          c['id'].toString(): (c['title'] ?? '').toString(),
      };
      ids.retainAll(_courseTitles.keys);
      final mine = await Backend.instance.quizzes.forCourses(ids.toList());
      _attempts = await Backend.instance.quizzes.myAttempts();
      if (!mounted) return;
      setState(() {
        _quizzes = mine;
        _loading = false;
        _message = ids.isEmpty
            ? 'Enroll in a course to unlock its quizzes.'
            : mine.isEmpty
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
                          final at = _attempts[q['id']];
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
                                '${_courseTitles[q['courseId']] ?? ''}'
                                '${_courseTitles[q['courseId']] == null ? '' : ' • '}'
                                '$n questions',
                              ),
                              trailing: at == null
                                  ? const Text('Not taken')
                                  : Text(
                                      'Best ${at['score']}/${at['total']}',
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
      await Backend.instance.quizzes.saveAttempt(
        widget.quiz['id'] as String,
        score: _score,
        total: _questions.length,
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
      appBar: AppBar(title: Text(title)),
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

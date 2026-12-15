import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';

/// Teacher: create, review and delete quizzes for my courses.
class TeacherQuizScreen extends StatefulWidget {
  const TeacherQuizScreen({super.key});

  @override
  State<TeacherQuizScreen> createState() => _TeacherQuizScreenState();
}

class _TeacherQuizScreenState extends State<TeacherQuizScreen> {
  List<Map<String, dynamic>> _courses = [];
  Map<String, String> get _titles => {
    for (final c in _courses) c['id'].toString(): (c['title'] ?? '').toString(),
  };

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    if (!backendReady || Backend.instance.uid == null) return;
    try {
      final rows = await Backend.instance.courses.watchMine().first;
      if (mounted) setState(() => _courses = rows);
    } catch (_) {}
  }

  Future<void> _create() async {
    if (_courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create or seed a course of yours first.'),
        ),
      );
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _NewQuizScreen(courses: _courses)),
    );
  }

  Future<void> _delete(Map<String, dynamic> quiz) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete quiz?'),
        content: Text('"${quiz['title']}" will be removed for all students.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Backend.instance.quizzes.delete(quiz['id'] as String);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not delete.')));
    }
  }

  Future<void> _results(Map<String, dynamic> quiz) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final rows = await Backend.instance.quizzes.attemptsFor(
        quiz['id'] as String,
      );
      final lines = <String>[];
      for (final r in rows) {
        final u = await Backend.instance.users.get(r['studentId'].toString());
        final name = (u?['name'] ?? '').toString().trim();
        lines.add(
          '${name.isEmpty ? (u?['email'] ?? 'Student') : name}: '
          '${r['score']}/${r['total']}  (${r['attempts'] ?? 1} tries)',
        );
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Results: ${quiz['title']}'),
          content: Text(
            lines.isEmpty
                ? 'No student has taken this quiz yet.'
                : lines.join('\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not load results.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = backendReady && Backend.instance.uid != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Quizzes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: live
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('New quiz'),
            )
          : null,
      body: SafeArea(
        child: !live
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Please sign in with a teacher account.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : StreamBuilder<List<Map<String, dynamic>>>(
                stream: Backend.instance.quizzes.watchMine(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(child: Text('Could not load quizzes.'));
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final quizzes = snap.data!;
                  if (quizzes.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No quizzes yet. Tap "New quiz" to add one.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: quizzes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final q = quizzes[i];
                      final n = (q['questions'] as List?)?.length ?? 0;
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.quiz_outlined),
                          title: Text(
                            (q['title'] ?? '').toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${_titles[q['courseId']] ?? 'Course'} • $n questions',
                          ),
                          onTap: () => _results(q),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Delete',
                            onPressed: () => _delete(q),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _QuestionDraft {
  final TextEditingController text = TextEditingController();
  final List<TextEditingController> options = List.generate(
    4,
    (_) => TextEditingController(),
  );
  int answer = 0;

  void dispose() {
    text.dispose();
    for (final o in options) {
      o.dispose();
    }
  }
}

class _NewQuizScreen extends StatefulWidget {
  final List<Map<String, dynamic>> courses;
  const _NewQuizScreen({required this.courses});

  @override
  State<_NewQuizScreen> createState() => _NewQuizScreenState();
}

class _NewQuizScreenState extends State<_NewQuizScreen> {
  final _title = TextEditingController();
  final List<_QuestionDraft> _drafts = [_QuestionDraft()];
  late String _courseId = widget.courses.first['id'].toString();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    String? error;
    final questions = <Map<String, dynamic>>[];
    if (_title.text.trim().isEmpty) error = 'Please enter a quiz title.';
    for (var i = 0; error == null && i < _drafts.length; i++) {
      final d = _drafts[i];
      final opts = [for (final o in d.options) o.text.trim()];
      if (d.text.text.trim().isEmpty) {
        error = 'Question ${i + 1} needs text.';
      } else if (opts.where((o) => o.isNotEmpty).length < 2) {
        error = 'Question ${i + 1} needs at least 2 options.';
      } else if (opts[d.answer].isEmpty) {
        error = 'Question ${i + 1}: the correct option is empty.';
      } else {
        // Drop empty options and re-map the correct answer's position.
        final kept = <String>[];
        var answerIndex = 0;
        for (var k = 0; k < opts.length; k++) {
          if (opts[k].isEmpty) continue;
          if (k == d.answer) answerIndex = kept.length;
          kept.add(opts[k]);
        }
        questions.add({
          'text': d.text.text.trim(),
          'options': kept,
          'answerIndex': answerIndex,
        });
      }
    }
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    setState(() => _saving = true);
    try {
      await Backend.instance.quizzes.create({
        'title': _title.text.trim(),
        'courseId': _courseId,
        'questions': questions,
      });
      messenger.showSnackBar(const SnackBar(content: Text('Quiz created.')));
      navigator.pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save. Is this a teacher account?'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New quiz')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Quiz title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _courseId,
              decoration: const InputDecoration(
                labelText: 'Course',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in widget.courses)
                  DropdownMenuItem(
                    value: c['id'].toString(),
                    child: Text(
                      (c['title'] ?? '').toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _courseId = v ?? _courseId),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < _drafts.length; i++) _questionCard(i),
            OutlinedButton.icon(
              onPressed: () => setState(() => _drafts.add(_QuestionDraft())),
              icon: const Icon(Icons.add),
              label: const Text('Add question'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save quiz'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _questionCard(int i) {
    final d = _drafts[i];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Question ${i + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (_drafts.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remove question',
                    onPressed: () => setState(() {
                      _drafts.removeAt(i).dispose();
                    }),
                  ),
              ],
            ),
            TextField(
              controller: d.text,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            const SizedBox(height: 8),
            const Text('Options (tap the circle for the correct one)'),
            for (var k = 0; k < d.options.length; k++)
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      d.answer == k
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                    ),
                    onPressed: () => setState(() => d.answer = k),
                  ),
                  Expanded(
                    child: TextField(
                      controller: d.options[k],
                      decoration: InputDecoration(labelText: 'Option ${k + 1}'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

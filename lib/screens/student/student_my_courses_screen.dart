import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';

class _Enrolled {
  final Map<String, dynamic> course;
  final Map<String, dynamic> enrollment;
  final List<Map<String, dynamic>> lessons;
  _Enrolled(this.course, this.enrollment, this.lessons);

  double get progress => (enrollment['progress'] as num?)?.toDouble() ?? 0.0;
  int get done => (enrollment['lessonsCompleted'] as num?)?.toInt() ?? 0;
}

/// Student: courses I enrolled in, with lesson checklist and progress.
class StudentMyCoursesScreen extends StatefulWidget {
  const StudentMyCoursesScreen({super.key});

  @override
  State<StudentMyCoursesScreen> createState() => _StudentMyCoursesScreenState();
}

class _StudentMyCoursesScreenState extends State<StudentMyCoursesScreen> {
  bool _loading = true;
  String? _message;
  List<_Enrolled> _items = [];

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
        _message = 'Please sign in from the Profile tab to see your courses.';
      });
      return;
    }
    try {
      final enr = (await Backend.instance.enrollments.watchMine().first)
          .where(
            (enrollment) =>
                [
                  'approved',
                  'enrolled',
                  'in_progress',
                  'completed',
                ].contains(enrollment['status']) ||
                enrollment['status'] == null,
          )
          .toList();
      final items = <_Enrolled>[];
      for (final e in enr) {
        final id = e['courseId'].toString();
        final c = await Backend.instance.courses.byId(id);
        if (c == null) continue;
        final lessons = await Backend.instance.courses.publishedLessons(id);
        items.add(_Enrolled(c, e, lessons));
      }
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _message = items.isEmpty
            ? 'You have not enrolled in any course yet. Open the Courses tab and tap Enroll.'
            : null;
      });
    } catch (error, stackTrace) {
      debugPrint('My Courses Firestore load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Could not load your courses. Pull down to try again.';
      });
    }
  }

  Future<void> _open(_Enrolled item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _EnrolledCourseScreen(item: item)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Courses',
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
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final it = _items[i];
                          return Card(
                            child: InkWell(
                              onTap: () => _open(it),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (it.course['title'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      (it.course['instructorName'] ?? '')
                                          .toString(),
                                    ),
                                    const SizedBox(height: 10),
                                    LinearProgressIndicator(
                                      value: it.progress
                                          .clamp(0.0, 1.0)
                                          .toDouble(),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${it.done} of ${it.lessons.length} lessons • ${(it.progress * 100).round()}%',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

class _EnrolledCourseScreen extends StatefulWidget {
  final _Enrolled item;
  const _EnrolledCourseScreen({required this.item});

  @override
  State<_EnrolledCourseScreen> createState() => _EnrolledCourseScreenState();
}

class _EnrolledCourseScreenState extends State<_EnrolledCourseScreen> {
  late final Set<String> _done = {
    for (final id
        in (widget.item.enrollment['completedLessons'] as List? ?? []))
      id.toString(),
  };

  String get _courseId => widget.item.course['id'].toString();

  void _openLesson(Map<String, dynamic> lesson) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text((lesson['title'] ?? '').toString()),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Text(
              [
                if ((lesson['description'] ?? '').toString().isNotEmpty)
                  lesson['description'].toString(),
                if ((lesson['content'] ?? '').toString().isNotEmpty)
                  lesson['content'].toString(),
                if ((lesson['learningObjectives'] ?? '').toString().isNotEmpty)
                  'Learning objectives:\n${lesson['learningObjectives']}',
                if ((lesson['arabicText'] ?? '').toString().isNotEmpty)
                  'Arabic text:\n${lesson['arabicText']}',
                if ((lesson['translation'] ?? '').toString().isNotEmpty)
                  'Translation or gloss:\n${lesson['translation']}',
                if ((lesson['examples'] ?? '').toString().isNotEmpty)
                  'Examples:\n${lesson['examples']}',
                if ((lesson['exercises'] ?? '').toString().isNotEmpty)
                  'Practice:\n${lesson['exercises']}',
              ].join('\n\n'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(String lessonId, bool value) async {
    final before = Set<String>.of(_done);
    setState(() => value ? _done.add(lessonId) : _done.remove(lessonId));
    try {
      await Backend.instance.enrollments.setCompleted(
        _courseId,
        _done.toList(),
        widget.item.lessons.length,
        lastLessonId: _done.isEmpty ? null : _done.last,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _done
          ..clear()
          ..addAll(before);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your progress.')),
      );
    }
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave this course?'),
        content: const Text('Your progress in this course will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Backend.instance.enrollments.leave(_courseId);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not leave the course.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessons = widget.item.lessons;
    final progress = lessons.isEmpty ? 0.0 : _done.length / lessons.length;
    Map<String, dynamic>? lastCompleted;
    if (_done.isNotEmpty) {
      for (final lesson in lessons) {
        if (lesson['id'] == _done.last) {
          lastCompleted = lesson;
          break;
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text((widget.item.course['title'] ?? '').toString()),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text((widget.item.course['description'] ?? '').toString()),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: progress.clamp(0.0, 1.0).toDouble()),
            const SizedBox(height: 6),
            Text('${_done.length} of ${lessons.length} lessons complete'),
            if (lastCompleted != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openLesson(lastCompleted!),
                icon: const Icon(Icons.play_arrow),
                label: Text(
                  'Continue from ${(lastCompleted['title'] ?? 'last lesson')}',
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (lessons.isEmpty)
              const Text('The teacher has not added lessons yet.'),
            for (final l in lessons)
              Card(
                child: CheckboxListTile(
                  value: _done.contains(l['id']),
                  onChanged: (v) => _toggle(l['id'].toString(), v ?? false),
                  title: Text((l['title'] ?? '').toString()),
                  subtitle: Text((l['description'] ?? '').toString()),
                  secondary: IconButton(
                    tooltip: 'Open lesson',
                    onPressed: () => _openLesson(l),
                    icon: const Icon(Icons.menu_book_outlined),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _leave,
              icon: const Icon(Icons.exit_to_app),
              label: const Text('Leave course'),
            ),
          ],
        ),
      ),
    );
  }
}

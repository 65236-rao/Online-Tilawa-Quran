import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';

/// Teacher: create, edit, publish/unpublish and delete courses, and manage
/// their lessons.
class TeacherCourseManagerScreen extends StatelessWidget {
  const TeacherCourseManagerScreen({super.key});

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _delete(BuildContext context, Map<String, dynamic> c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete course?'),
        content: Text(
          '"${c['title']}" and its lessons will be removed. Student enrollments are not deleted.',
        ),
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
      await Backend.instance.courses.deleteWithLessons(c['id'] as String);
    } catch (_) {
      if (context.mounted) _snack(context, 'Could not delete the course.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = backendReady && Backend.instance.uid != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manage Courses',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: live
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const _CourseFormScreen(),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('New course'),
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
                stream: Backend.instance.courses.watchMine(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(
                      child: Text(
                        'Could not load courses. Is this a teacher account?',
                      ),
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rows = snap.data!;
                  if (rows.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No courses yet. Tap "New course" to create one.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final c = rows[i];
                      final published = c['published'] == true;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    iconForCategory(
                                      (c['category'] ?? '').toString(),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      (c['title'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (v) {
                                      if (v == 'edit') {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                _CourseFormScreen(course: c),
                                          ),
                                        );
                                      } else if (v == 'lessons') {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) =>
                                                _LessonsScreen(course: c),
                                          ),
                                        );
                                      } else {
                                        _delete(context, c);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'lessons',
                                        child: Text('Manage lessons'),
                                      ),
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Text(
                                '${c['category'] ?? ''} • ${c['level'] ?? ''} • ${(c['studentCount'] as num?)?.toInt() ?? 0} students',
                              ),
                              Row(
                                children: [
                                  const Text('Published (visible to students)'),
                                  const Spacer(),
                                  Switch(
                                    value: published,
                                    onChanged: (v) async {
                                      try {
                                        await Backend.instance.courses.update(
                                          c['id'] as String,
                                          {'published': v},
                                        );
                                      } catch (_) {
                                        if (context.mounted) {
                                          _snack(context, 'Could not update.');
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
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

class _CourseFormScreen extends StatefulWidget {
  final Map<String, dynamic>? course;
  const _CourseFormScreen({this.course});

  @override
  State<_CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<_CourseFormScreen> {
  static const _categories = [
    'Quran Reading',
    'Tajweed',
    'Memorization',
    'Arabic',
  ];
  static const _levels = ['Beginner', 'Intermediate', 'Advanced'];

  late final _title = TextEditingController(text: _v('title'));
  late final _duration = TextEditingController(text: _v('duration'));
  late final _description = TextEditingController(text: _v('description'));
  late final _instructor = TextEditingController(text: _v('instructorName'));
  late final _bio = TextEditingController(text: _v('instructorBio'));
  late String _category = _categories.contains(_v('category'))
      ? _v('category')
      : _categories.first;
  late String _level = _levels.contains(_v('level'))
      ? _v('level')
      : _levels.first;
  late bool _published = widget.course?['published'] == true;
  bool _saving = false;

  String _v(String k) => (widget.course?[k] ?? '').toString();

  @override
  void dispose() {
    _title.dispose();
    _duration.dispose();
    _description.dispose();
    _instructor.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_title.text.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please enter a course title.')),
      );
      return;
    }
    final data = <String, dynamic>{
      'title': _title.text.trim(),
      'category': _category,
      'level': _level,
      'duration': _duration.text.trim(),
      'description': _description.text.trim(),
      'instructorName': _instructor.text.trim(),
      'instructorBio': _bio.text.trim(),
      'published': _published,
    };
    setState(() => _saving = true);
    try {
      if (widget.course == null) {
        await Backend.instance.courses.create(data);
      } else {
        await Backend.instance.courses.update(
          widget.course!['id'] as String,
          data,
        );
      }
      navigator.pop();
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
      appBar: AppBar(
        title: Text(widget.course == null ? 'New course' : 'Edit course'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Course title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _level,
              decoration: const InputDecoration(
                labelText: 'Level',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final l in _levels)
                  DropdownMenuItem(value: l, child: Text(l)),
              ],
              onChanged: (v) => setState(() => _level = v ?? _level),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _duration,
              decoration: const InputDecoration(
                labelText: 'Duration (e.g. 8 weeks)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _instructor,
              decoration: const InputDecoration(
                labelText: 'Instructor name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bio,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Instructor bio',
                border: OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Published'),
              subtitle: const Text('Students can only see published courses'),
              value: _published,
              onChanged: (v) => setState(() => _published = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save course'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonsScreen extends StatefulWidget {
  final Map<String, dynamic> course;
  const _LessonsScreen({required this.course});

  @override
  State<_LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<_LessonsScreen> {
  List<Map<String, dynamic>> _lessons = [];
  bool _loading = true;

  String get _courseId => widget.course['id'] as String;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await Backend.instance.courses.lessons(_courseId);
      if (!mounted) return;
      setState(() {
        _lessons = rows;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final title = TextEditingController();
    final duration = TextEditingController(text: '15 min');
    var preview = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add lesson'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Lesson title'),
              ),
              TextField(
                controller: duration,
                decoration: const InputDecoration(labelText: 'Duration'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Free preview'),
                value: preview,
                onChanged: (v) => setD(() => preview = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    final t = title.text.trim();
    final d = duration.text.trim();
    title.dispose();
    duration.dispose();
    if (ok != true || t.isEmpty) return;
    try {
      await Backend.instance.courses.addLesson(_courseId, {
        'title': t,
        'duration': d,
        'isPreview': preview,
        'order': _lessons.length + 1,
      });
      _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not add lesson.')));
    }
  }

  Future<void> _remove(Map<String, dynamic> l) async {
    try {
      await Backend.instance.courses.deleteLesson(_courseId, l['id'] as String);
      _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not delete.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Lessons: ${widget.course['title']}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Add lesson'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _lessons.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No lessons yet. Tap "Add lesson".',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: _lessons.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final l = _lessons[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text((l['title'] ?? '').toString()),
                      subtitle: Text(
                        '${l['duration'] ?? ''}${l['isPreview'] == true ? ' • Free preview' : ''}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _remove(l),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

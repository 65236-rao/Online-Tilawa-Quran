import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';

String _fmt(dynamic v) {
  if (v is! Timestamp) return 'No due date';
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final d = v.toDate();
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

/// Teacher: create assignments and grade student submissions.
class TeacherAssignmentManagerScreen extends StatefulWidget {
  const TeacherAssignmentManagerScreen({super.key});

  @override
  State<TeacherAssignmentManagerScreen> createState() =>
      _TeacherAssignmentManagerScreenState();
}

class _TeacherAssignmentManagerScreenState
    extends State<TeacherAssignmentManagerScreen> {
  List<Map<String, dynamic>> _courses = [];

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

  String _courseTitle(dynamic id) {
    for (final c in _courses) {
      if (c['id'] == id) return (c['title'] ?? '').toString();
    }
    return '';
  }

  Future<void> _create() async {
    if (_courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a course first (Teacher > Manage Courses).'),
        ),
      );
      return;
    }
    final title = TextEditingController();
    final desc = TextEditingController();
    var courseId = _courses.first['id'].toString();
    DateTime due = DateTime.now().add(const Duration(days: 7));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('New assignment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                TextField(
                  controller: desc,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Instructions'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: courseId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Course'),
                  items: [
                    for (final c in _courses)
                      DropdownMenuItem(
                        value: c['id'].toString(),
                        child: Text(
                          (c['title'] ?? '').toString(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setD(() => courseId = v ?? courseId),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('Due ${_fmt(Timestamp.fromDate(due))}'),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: due,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 1),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (d != null) setD(() => due = d);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    final t = title.text.trim();
    final d = desc.text.trim();
    title.dispose();
    desc.dispose();
    if (ok != true || t.isEmpty) return;
    try {
      await Backend.instance.assignments.create({
        'title': t,
        'description': d,
        'courseId': courseId,
        'dueDate': Timestamp.fromDate(due),
        'status': 'Pending',
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create. Is this a teacher account?'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = backendReady && Backend.instance.uid != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Assignments & Grading',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: live
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('New assignment'),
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
                stream: Backend.instance.assignments.watchMine(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Could not load assignments. Make sure the Firestore indexes are deployed (firebase deploy --only firestore).',
                          textAlign: TextAlign.center,
                        ),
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
                          'No assignments yet. Tap "New assignment".',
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
                      final a = rows[i];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.assignment_outlined),
                          title: Text(
                            (a['title'] ?? '').toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${_courseTitle(a['courseId'])} • Due ${_fmt(a['dueDate'])}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              try {
                                await Backend.instance.assignments.delete(
                                  a['id'] as String,
                                );
                              } catch (_) {}
                            },
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _SubmissionsScreen(assignment: a),
                            ),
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

class _SubmissionsScreen extends StatefulWidget {
  final Map<String, dynamic> assignment;
  const _SubmissionsScreen({required this.assignment});

  @override
  State<_SubmissionsScreen> createState() => _SubmissionsScreenState();
}

class _SubmissionsScreenState extends State<_SubmissionsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  final Map<String, String> _names = {};

  String get _id => widget.assignment['id'] as String;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await Backend.instance.assignments.submissions(_id);
      for (final r in rows) {
        final sid = r['id'].toString();
        try {
          final u = await Backend.instance.users.get(sid);
          final n = (u?['name'] ?? '').toString().trim();
          _names[sid] = n.isNotEmpty
              ? n
              : (u?['email'] ?? 'Student').toString();
        } catch (_) {
          _names[sid] = 'Student';
        }
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _grade(Map<String, dynamic> r) async {
    final grade = TextEditingController(text: (r['grade'] ?? '').toString());
    final feedback = TextEditingController(
      text: (r['feedback'] ?? '').toString(),
    );
    final sid = r['id'].toString();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_names[sid] ?? 'Student'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Submitted answer',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text((r['text'] ?? '(no text)').toString()),
              const SizedBox(height: 12),
              TextField(
                controller: grade,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Grade (number)'),
              ),
              TextField(
                controller: feedback,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Feedback'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save grade'),
          ),
        ],
      ),
    );
    final g = num.tryParse(grade.text.trim());
    final f = feedback.text.trim();
    grade.dispose();
    feedback.dispose();
    if (ok != true) return;
    if (g == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a numeric grade.')),
      );
      return;
    }
    try {
      await Backend.instance.assignments.grade(_id, sid, grade: g, feedback: f);
      _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not save grade.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text((widget.assignment['title'] ?? 'Submissions').toString()),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _rows.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No submissions yet.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _rows.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final r = _rows[i];
                  final graded = r['grade'] != null;
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        graded
                            ? Icons.check_circle
                            : Icons.pending_actions_outlined,
                      ),
                      title: Text(_names[r['id'].toString()] ?? 'Student'),
                      subtitle: Text(
                        (r['text'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        graded ? 'Grade ${r['grade']}' : 'Not graded',
                      ),
                      onTap: () => _grade(r),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

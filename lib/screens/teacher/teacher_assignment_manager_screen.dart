import 'package:flutter/material.dart';

import '../../services/api/api_teacher_course_service.dart';
import '../../services/api/api_assignment_service.dart';

String _fmt(String? v) {
  if (v == null || v.isEmpty) return 'No due date';
  try {
    final d = DateTime.tryParse(v);
    if (d == null) return v;
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  } catch (_) {
    return v;
  }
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
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      setState(() {
        _loading = true;
        _loadError = null;
      });
      final rows = await ApiTeacherCourseService.instance.getMine();
      if (mounted) setState(() => _courses = rows);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
    if (mounted) setState(() => _loading = false);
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
    var courseId = _courses.first['id'];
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
                DropdownButtonFormField<dynamic>(
                  initialValue: courseId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Course'),
                  items: [
                    for (final c in _courses)
                      DropdownMenuItem(
                        value: c['id'],
                        child: Text(
                          (c['title'] ?? '').toString(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setD(() => courseId = v),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text('Due ${_fmt(due.toIso8601String())}'),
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
      await ApiAssignmentService.instance.createAssignment(
        courseId: courseId as int,
        title: t,
        instructions: d,
        dueDate: _fmtIso(due),
      );
      if (!mounted) return;
      setState(() {}); // reload the assignment list
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Assignment created.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create. Is this a teacher account?'),
        ),
      );
    }
  }

  String _fmtIso(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final live = _courses.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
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
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 16),
                      Text(
                        'Could not load courses.',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _loadError!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red[600]),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _loadCourses,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : !live
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Please sign in with a teacher account and create a course.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : FutureBuilder<List<Map<String, dynamic>>>(
                future: _loadAllAssignments(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Could not load assignments.',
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
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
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
                            '${_courseTitle(a['course_id'])} • Due ${_fmt((a['due_date'] ?? '').toString().isEmpty ? null : a['due_date'])}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              // Delete not supported by API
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

  Future<List<Map<String, dynamic>>> _loadAllAssignments() async {
    final all = <Map<String, dynamic>>[];
    for (final c in _courses) {
      final cid = c['id'];
      if (cid == null) continue;
      try {
        final asgs = await ApiAssignmentService.instance.getForCourse(cid);
        for (final a in asgs) {
          a['course_id'] = cid;
          all.add(a);
        }
      } catch (_) {}
    }
    return all;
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final aid = widget.assignment['id'];
      if (aid == null) throw Exception('Missing assignment id');
      final rows = await ApiAssignmentService.instance
          .getSubmissions(int.tryParse(aid.toString()) ?? 0);
      _names.clear();
      for (final r in rows) {
        _names[r['id'].toString()] =
            (r['student_name'] ?? 'Student').toString();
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
              Text((r['submission_text'] ?? '(no text)').toString()),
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
      await ApiAssignmentService.instance.gradeSubmission(
        submissionId: int.tryParse(sid) ?? 0,
        grade: g.toDouble(),
        feedback: f,
      );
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
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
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
                separatorBuilder: (_, _) => const SizedBox(height: 8),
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
                        (r['submission_text'] ?? '').toString(),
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

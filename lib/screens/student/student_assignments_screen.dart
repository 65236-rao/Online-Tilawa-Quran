import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/course_mapper.dart';

String _fmtDate(dynamic v) {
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

/// One assignment together with my own submission (if any).
class _Item {
  final Map<String, dynamic> assignment;
  final String courseTitle;
  Map<String, dynamic>? submission;
  _Item(this.assignment, this.courseTitle, this.submission);

  bool get submitted => submission != null;
  bool get graded => submission?['grade'] != null;
  bool get overdue {
    final due = assignment['dueDate'];
    return !submitted &&
        due is Timestamp &&
        due.toDate().isBefore(DateTime.now());
  }
}

/// Student: assignments of the courses I am enrolled in.
class StudentAssignmentsScreen extends StatefulWidget {
  const StudentAssignmentsScreen({super.key});

  @override
  State<StudentAssignmentsScreen> createState() =>
      _StudentAssignmentsScreenState();
}

class _StudentAssignmentsScreenState extends State<StudentAssignmentsScreen> {
  bool _loading = true;
  String? _message; // shown instead of the list (sign in / error / empty)
  List<_Item> _items = [];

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
        _message =
            'Please sign in from the Profile tab to see your assignments.';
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
      final ids = [for (final e in approved) e['courseId'].toString()];
      if (ids.isEmpty) {
        setState(() {
          _loading = false;
          _items = [];
          _message = 'Enroll in a course to receive assignments.';
        });
        return;
      }
      final courses = await Backend.instance.courses.watchPublished().first;
      final titles = {
        for (final c in courses)
          c['id'].toString(): (c['title'] ?? '').toString(),
      };
      ids.removeWhere((id) => !titles.containsKey(id));
      final rows = await Backend.instance.assignments.forCourses(ids);
      rows.sort((a, b) {
        final x = a['dueDate'], y = b['dueDate'];
        if (x is Timestamp && y is Timestamp) return x.compareTo(y);
        return 0;
      });
      final items = <_Item>[];
      for (final a in rows) {
        Map<String, dynamic>? sub;
        try {
          sub = await Backend.instance.assignments.mySubmission(
            a['id'] as String,
          );
        } catch (_) {}
        items.add(_Item(a, titles[a['courseId']] ?? '', sub));
      }
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _message = items.isEmpty
            ? 'No assignments yet. Check back soon.'
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Could not load assignments. Pull down to try again.';
      });
    }
  }

  Future<void> _open(_Item item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _AssignmentDetailScreen(item: item)),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Assignments',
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
                          final String status = it.graded
                              ? 'Graded: ${it.submission!['grade']}'
                              : it.submitted
                              ? 'Submitted'
                              : it.overdue
                              ? 'Overdue'
                              : 'To do';
                          final Color chip = it.graded
                              ? scheme.primary
                              : it.submitted
                              ? scheme.tertiary
                              : it.overdue
                              ? scheme.error
                              : scheme.outline;
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.assignment_outlined),
                              title: Text(
                                (it.assignment['title'] ?? '').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${it.courseTitle.isEmpty ? '' : '${it.courseTitle} • '}'
                                'Due ${_fmtDate(it.assignment['dueDate'])}',
                              ),
                              trailing: Text(
                                status,
                                style: TextStyle(
                                  color: chip,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onTap: () => _open(it),
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

class _AssignmentDetailScreen extends StatefulWidget {
  final _Item item;
  const _AssignmentDetailScreen({required this.item});

  @override
  State<_AssignmentDetailScreen> createState() =>
      _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState extends State<_AssignmentDetailScreen> {
  late final TextEditingController _answer;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _answer = TextEditingController(
      text: (widget.item.submission?['text'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _answer.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (text.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please write your answer first.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await Backend.instance.assignments.submit(
        widget.item.assignment['id'] as String,
        text: text,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Your work has been submitted.')),
      );
      navigator.pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not submit right now. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.item.assignment;
    final sub = widget.item.submission;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text((a['title'] ?? 'Assignment').toString())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.item.courseTitle.isNotEmpty)
              Text(widget.item.courseTitle, style: textTheme.labelLarge),
            const SizedBox(height: 4),
            Text('Due ${_fmtDate(a['dueDate'])}', style: textTheme.bodyMedium),
            const SizedBox(height: 16),
            Text(
              (a['description'] ?? 'No description provided.').toString(),
              style: textTheme.bodyLarge,
            ),
            if (widget.item.graded) ...[
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Grade: ${sub!['grade']}',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if ((sub['feedback'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('Feedback: ${sub['feedback']}'),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Your answer',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _answer,
              minLines: 5,
              maxLines: 12,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Write your answer here',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.item.submitted ? 'Resubmit' : 'Submit'),
            ),
          ],
        ),
      ),
    );
  }
}

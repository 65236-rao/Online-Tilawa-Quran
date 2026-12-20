
import 'package:flutter/material.dart';

import '../../services/api/api_assignment_service.dart';
import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_courses_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';

String _fmtDate(dynamic v) {
  if (v == null || v.toString().isEmpty) return 'No due date';
  try {
    final d = DateTime.tryParse(v.toString());
    if (d == null) return 'No due date';
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  } catch (_) {
    return 'No due date';
  }
}

class _Item {
  final Map<String, dynamic> assignment;
  final String courseTitle;
  Map<String, dynamic>? submission;
  _Item(this.assignment, this.courseTitle, this.submission);

  bool get submitted => submission != null;
  bool get graded => submission?['grade'] != null;
  bool get overdue {
    final due = assignment['due_date'];
    if (due == null || due.toString().isEmpty) return false;
    final d = DateTime.tryParse(due.toString());
    return !submitted && d != null && d.isBefore(DateTime.now());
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
  int _tab = 0;
  bool _loading = true;
  String? _message;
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

    try {
      final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
      final approved = enrollments.where(
        (e) =>
            ['approved', 'enrolled', 'in_progress', 'completed']
                .contains(e['status']) ||
            e['status'] == null,
      );
      final ids = [for (final e in approved) e['course_id']];
      ids.removeWhere((id) => id == null);
      if (ids.isEmpty) {
        setState(() {
          _loading = false;
          _items = [];
          _message = 'Enroll in a course to receive assignments.';
        });
        return;
      }

      final courseIds = ids.cast<int>().toSet().toList();
      final titles = <int, String>{};
      for (final cid in courseIds) {
        try {
          final resp = await httpGetCourse(cid);
          if (resp != null) {
            titles[cid] = (resp['title'] ?? '').toString();
          }
        } catch (_) {}
      }

      final items = <_Item>[];
      for (final cid in courseIds) {
        try {
          final rows = await ApiAssignmentService.instance.getForCourse(cid);
          for (final a in rows) {
            Map<String, dynamic>? sub;
            try {
              sub = await ApiAssignmentService.instance.mySubmission(a['id']);
            } catch (_) {}
            items.add(_Item(a, titles[cid] ?? '', sub));
          }
        } catch (_) {}
      }

      items.sort((a, b) {
        final x = a.assignment['due_date'];
        final y = b.assignment['due_date'];
        if (x != null && y != null) {
          final dx = DateTime.tryParse(x.toString());
          final dy = DateTime.tryParse(y.toString());
          if (dx != null && dy != null) return dx.compareTo(dy);
        }
        return 0;
      });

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

  Future<Map<String, dynamic>?> httpGetCourse(int courseId) async {
    return ApiCoursesService.instance.getCourse(courseId);
  }

  Future<void> _open(_Item item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _AssignmentDetailScreen(item: item)),
    );
    if (changed == true) _load();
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
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          TPillTabs(
                            labels: [
                              'To do (${_items.where((it) => !it.submitted).length})',
                              'Submitted',
                              'Graded',
                            ],
                            selected: _tab,
                            onChanged: (i) => setState(() => _tab = i),
                          ),
                          const SizedBox(height: 14),
                          ...() {
                            final shown = _items.where((it) {
                              if (_tab == 0) return !it.submitted;
                              if (_tab == 1) return it.submitted && !it.graded;
                              return it.graded;
                            }).toList();
                            if (shown.isEmpty) {
                              return [
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 40),
                                  child: Text(
                                    'Nothing here yet.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.muted),
                                  ),
                                ),
                              ];
                            }
                            return [
                              for (final it in shown) ...[
                                _card(it),
                                const SizedBox(height: 10),
                              ],
                            ];
                          }(),
                        ],
                      ),
              ),
      ),
    );
  }

  Widget _card(_Item it) {
    final Widget chip = it.graded
        ? TChip('${it.submission!['grade']}')
        : it.submitted
        ? const TChip('Submitted')
        : it.overdue
        ? TChip.danger('Overdue')
        : TChip.warning('Due ${_fmtDate(it.assignment['due_date'])}');
    return TCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _open(it),
      child: Row(
        children: [
          TIconBox(
            it.submitted ? Icons.check_rounded : Icons.assignment_rounded,
            background: it.submitted ? AppColors.paleGreen : AppColors.goldSoft,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (it.assignment['title'] ?? '').toString(),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${it.courseTitle.isEmpty ? '' : '${it.courseTitle} • '}'
                  '${it.graded ? 'Graded' : it.submitted ? 'Submitted, not graded yet' : 'Due ${_fmtDate(it.assignment['due_date'])}'}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          chip,
        ],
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
      text: (widget.item.submission?['submission_text'] ?? '').toString(),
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
      final assignmentId = widget.item.assignment['id'];
      if (assignmentId is! int) {
        throw Exception('Invalid assignment ID.');
      }
      await ApiAssignmentService.instance.submitAssignment(
        assignmentId: assignmentId,
        submissionText: text,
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
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text((a['title'] ?? 'Assignment').toString()),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.item.courseTitle.isNotEmpty)
              Text(widget.item.courseTitle, style: textTheme.labelLarge),
            const SizedBox(height: 4),
            Text('Due ${_fmtDate(a['due_date'])}', style: textTheme.bodyMedium),
            const SizedBox(height: 16),
            Text(
              ((a['description'] ?? a['instructions'] ?? '').toString().isNotEmpty
                      ? (a['description'] ?? a['instructions']).toString()
                      : 'No description provided.'),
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

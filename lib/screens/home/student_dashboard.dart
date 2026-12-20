import 'package:flutter/material.dart';

import '../../services/api/api_assignment_service.dart';
import '../../services/api/api_courses_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../services/api/api_result_service.dart';
import '../../services/firebase/fb.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';

/// Top part of the student Home: goal ring, stats, continue learning and
/// assignments due soon (Figma "Student · Dashboard").
class StudentDashboard extends StatefulWidget {
  final Listenable refresh;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenResults;
  final VoidCallback onOpenAssignments;
  final void Function(int courseId) onOpenCourse;

  const StudentDashboard({
    super.key,
    required this.refresh,
    required this.onOpenCourses,
    required this.onOpenResults,
    required this.onOpenAssignments,
    required this.onOpenCourse,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  bool _loaded = false;
  int _courses = 0;
  int _done = 0;
  int _total = 0;
  double? _avg;
  Map<String, dynamic>? _current;
  String _teacher = '';
  List<Map<String, dynamic>> _due = [];

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await apiProgressService.getMyProgress();
      final courses = List<Map<String, dynamic>>.from(
        (data['courses'] as List?) ?? const [],
      );
      Map<String, dynamic>? current;
      for (final c in courses) {
        if (Fb.toInt(c['completed_lessons']) < Fb.toInt(c['total_lessons'])) {
          current = c;
          break;
        }
      }
      current ??= courses.isNotEmpty ? courses.first : null;

      Future<double?> loadAvg() async {
        try {
          final r = await ApiResultService().getMyResults();
          final a = (r['summary'] as Map?)?['average_percentage'];
          return a is num ? a.toDouble() : null;
        } catch (_) {
          return null;
        }
      }

      Future<String> loadTeacher() async {
        if (current == null) return '';
        try {
          final c = await ApiCoursesService.instance.getCourse(
            Fb.toInt(current['course_id']),
          );
          return (c?['teacher_name'] ?? '').toString();
        } catch (_) {
          return '';
        }
      }

      Future<List<Map<String, dynamic>>> loadDue(Map<String, dynamic> c) async {
        try {
          final list = await ApiAssignmentService.instance.getForCourse(
            Fb.toInt(c['course_id']),
          );
          final subs = await Future.wait([
            for (final a in list)
              ApiAssignmentService.instance.mySubmission(Fb.toInt(a['id'])),
          ]);
          return [
            for (var i = 0; i < list.length; i++)
              if (subs[i] == null) list[i],
          ];
        } catch (_) {
          return [];
        }
      }

      final results = await Future.wait<Object?>([
        loadAvg(),
        loadTeacher(),
        Future.wait([for (final c in courses) loadDue(c)]),
      ]);
      final avg = results[0] as double?;
      final teacher = results[1] as String;
      final due = [
        for (final l in results[2] as List<List<Map<String, dynamic>>>) ...l,
      ];
      due.sort((a, b) => (a['due_date'] ?? '9999').toString().compareTo(
        (b['due_date'] ?? '9999').toString(),
      ));

      if (!mounted) return;
      setState(() {
        _courses = courses.length;
        _done = Fb.toInt(data['completed_lessons']);
        _total = Fb.toInt(data['total_lessons']);
        _avg = avg;
        _current = current;
        _teacher = teacher;
        _due = due.take(3).toList();
        _loaded = true;
      });
    } catch (e) {
      debugPrint('Student dashboard failed: $e');
      if (mounted) setState(() => _loaded = true);
    }
  }

  String _dueLabel(dynamic raw) {
    final d = DateTime.tryParse((raw ?? '').toString());
    if (d == null) return 'No due date';
    final today = DateTime.now();
    final days = DateTime(d.year, d.month, d.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days < 0) return 'Overdue';
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    return 'Due in $days days';
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final pct = _total > 0 ? _done / _total : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _goalCard(pct),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                Icons.school,
                '$_courses',
                'Courses',
                'Enrolled',
                widget.onOpenCourses,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                Icons.star_rounded,
                _avg == null ? '—' : '${_avg!.round()}%',
                'Avg. score',
                'Across quizzes',
                widget.onOpenResults,
              ),
            ),
          ],
        ),
        if (_current != null) ...[
          const SizedBox(height: 20),
          TSectionTitle(
            'Continue learning',
            action: 'See all',
            onAction: widget.onOpenCourses,
          ),
          _continueCard(_current!),
        ],
        if (_due.isNotEmpty) ...[
          const SizedBox(height: 20),
          TSectionTitle(
            'Due soon',
            action: 'See all',
            onAction: widget.onOpenAssignments,
          ),
          for (final a in _due) ...[
            TCard(
              padding: const EdgeInsets.all(12),
              onTap: widget.onOpenAssignments,
              child: Row(
                children: [
                  const TIconBox(
                    Icons.assignment_rounded,
                    background: AppColors.goldSoft,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (a['title'] ?? 'Assignment').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Assignment • ${_dueLabel(a['due_date'])}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TChip.warning('Due'),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  Widget _goalCard(double pct) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.emerald,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'STUDENT DASHBOARD',
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _total == 0
                    ? 'Enroll in a course to start tracking your progress.'
                    : pct >= 1
                    ? 'Mashallah — you finished all your lessons!'
                    : 'Keep going — you are ${(pct * 100).round()}% '
                          'through your lessons.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$_done of $_total lessons done',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: pct,
                strokeWidth: 5,
                color: AppColors.gold,
                backgroundColor: Colors.white.withValues(alpha: 0.15),
              ),
              Center(
                child: Text(
                  '${(pct * 100).round()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _statCard(
    IconData icon,
    String value,
    String label,
    String caption,
    VoidCallback onTap,
  ) => TCard(
    onTap: onTap,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TIconBox(icon, size: 28),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _continueCard(Map<String, dynamic> c) {
    final total = Fb.toInt(c['total_lessons']);
    final done = Fb.toInt(c['completed_lessons']);
    final next = c['next_lesson'] as Map?;
    final sub = [
      if (_teacher.isNotEmpty) _teacher,
      if (next != null) 'Next: ${next['title'] ?? ''}',
    ].join(' • ');
    return TCard(
      onTap: () => widget.onOpenCourse(Fb.toInt(c['course_id'])),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TIconBox(
                Icons.menu_book_rounded,
                size: 36,
                background: AppColors.emerald,
                color: AppColors.goldSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (c['title'] ?? 'Course').toString(),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TProgress(total == 0 ? 0 : done / total),
          const SizedBox(height: 8),
          Text(
            '$done of $total lessons complete',
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

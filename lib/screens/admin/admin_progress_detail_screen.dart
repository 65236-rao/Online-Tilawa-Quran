import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Safely coerces API values that may arrive as int, double, numeric String, or null.
num _toNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

int _toInt(dynamic v) => _toNum(v).toInt();
double _toDouble(dynamic v) => _toNum(v).toDouble();

/// Detail view for one Admin → Overview → Learning Progress metric card.
/// All data comes from GET /api/progress/admin/overview (passed in memory).
class AdminProgressDetailScreen extends StatelessWidget {
  final String metric; // students | courses | completed | in_progress | records | avg
  final Map<String, dynamic> data;

  const AdminProgressDetailScreen({
    super.key,
    required this.metric,
    required this.data,
  });

  Map<String, dynamic> get _overview =>
      (data['overview'] as Map?)?.cast<String, dynamic>() ?? {};
  List<Map<String, dynamic>> get _courses =>
      ((data['courses'] as List?) ?? [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
  List<Map<String, dynamic>> get _students =>
      ((data['students'] as List?) ?? [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
  List<Map<String, dynamic>> get _activity =>
      ((data['recent_activity'] as List?) ?? [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();

  String get _title => switch (metric) {
        'students' => 'Students with Progress',
        'courses' => 'Courses with Progress',
        'completed' => 'Completed Lessons',
        'in_progress' => 'Lessons In Progress',
        'records' => 'Total Progress Records',
        'avg' => 'Average Completion',
        _ => 'Progress Details',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: Text(_title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {},
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: _buildBody(),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildBody() {
    switch (metric) {
      case 'students':
        return _studentList();
      case 'courses':
        return _courseList(sortByCompletion: false);
      case 'completed':
        return _completedView();
      case 'in_progress':
        return _inProgressView();
      case 'records':
        return _recordsView();
      case 'avg':
        return _courseList(sortByCompletion: true);
      default:
        return [const Center(child: Text('Unknown metric.'))];
    }
  }

  Widget _headerCard(String label, String value, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: AppColors.emerald),
        title: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        trailing: Text(value,
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink)),
      ),
    );
  }

  List<Widget> _studentList() {
    final students = _students;
    return [
      _headerCard('Students with progress records',
          '${_overview['total_students_with_progress'] ?? students.length}',
          Icons.school_outlined),
      if (students.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('No student progress recorded yet.')),
        )
      else
        ...students.map((s) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1A2E7D5B),
                  child: Icon(Icons.person_outline, color: AppColors.emerald),
                ),
                title: Text((s['student_name'] ?? 'Unknown').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${s['student_email'] ?? ''}\n'
                  '${s['completed_lessons'] ?? 0} completed · '
                  '${s['in_progress_lessons'] ?? 0} in progress · '
                  '${s['courses_touched'] ?? 0} course(s)',
                ),
                isThreeLine: true,
              ),
            )),
    ];
  }

  List<Widget> _courseList({required bool sortByCompletion}) {
    final courses = List<Map<String, dynamic>>.from(_courses);
    if (sortByCompletion) {
      courses.sort((a, b) => _toDouble(b['completion_percentage'])
          .compareTo(_toDouble(a['completion_percentage'])));
    } else {
      courses.sort((a, b) => _toInt(b['enrolled_students'])
          .compareTo(_toInt(a['enrolled_students'])));
    }

    return [
      _headerCard(
        sortByCompletion ? 'Average course completion' : 'Courses with progress',
        sortByCompletion
            ? '${_avgCompletion(courses)}%'
            : '${_overview['total_courses_with_progress'] ?? courses.length}',
        sortByCompletion ? Icons.trending_up_outlined : Icons.menu_book_outlined,
      ),
      if (courses.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('No course progress recorded yet.')),
        )
      else
        ...courses.map((c) {
          final pct = _toDouble(c['completion_percentage']);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((c['course_title'] ?? 'Course').toString(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (pct / 100).clamp(0.0, 1.0),
                      minHeight: 7,
                      color: AppColors.emerald,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${c['total_completed_lessons'] ?? 0} completed · '
                    '${c['total_in_progress_lessons'] ?? 0} in progress · '
                    '${c['enrolled_students'] ?? 0} enrolled student(s) · '
                    '${pct.round()}%',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          );
        }),
    ];
  }

  double _avgCompletion(List<Map<String, dynamic>> courses) {
    if (courses.isEmpty) return 0;
    final sum = courses.fold<double>(
        0, (acc, c) => acc + (_toDouble(c['completion_percentage'])));
    return sum / courses.length;
  }

  List<Widget> _completedView() {
    return [
      _headerCard('Completed lesson records',
          '${_overview['total_completed'] ?? 0}', Icons.check_circle_outlined),
      _headerCard('Recent completions (latest 10)', '${_activity.length}',
          Icons.history),
      if (_activity.isEmpty)
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('No completed lessons yet.')),
        )
      else
        ..._activity.map((a) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(Icons.check_circle_outline,
                    color: AppColors.emerald),
                title: Text((a['lesson_title'] ?? 'Lesson').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '${a['student_name'] ?? 'Student'} · ${a['course_title'] ?? ''}\n'
                  '${a['completed_at'] ?? ''}',
                ),
                isThreeLine: true,
              ),
            )),
    ];
  }

  List<Widget> _inProgressView() {
    final courses = List<Map<String, dynamic>>.from(_courses)
      ..sort((a, b) => _toInt(b['total_in_progress_lessons'])
          .compareTo(_toInt(a['total_in_progress_lessons'])));
    return [
      _headerCard('Lessons currently in progress',
          '${_overview['total_in_progress'] ?? 0}', Icons.play_circle_outlined),
      if (courses.every((c) =>
          _toInt(c['total_in_progress_lessons']) == 0))
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('No lessons in progress right now.')),
        )
      else
        ...courses
            .where((c) =>
                _toInt(c['total_in_progress_lessons']) > 0)
            .map((c) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(Icons.play_circle_outline,
                        color: AppColors.gold),
                    title: Text((c['course_title'] ?? 'Course').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${c['total_in_progress_lessons']} lesson(s) in progress · '
                      '${c['enrolled_students'] ?? 0} enrolled student(s)',
                    ),
                  ),
                )),
    ];
  }

  List<Widget> _recordsView() {
    final courses = List<Map<String, dynamic>>.from(_courses);
    return [
      _headerCard('Total progress records',
          '${_overview['total_progress_records'] ?? 0}', Icons.analytics_outlined),
      _headerCard('Students with progress',
          '${_overview['total_students_with_progress'] ?? 0}',
          Icons.school_outlined),
      _headerCard('Courses with progress',
          '${_overview['total_courses_with_progress'] ?? 0}',
          Icons.menu_book_outlined),
      const SizedBox(height: 8),
      const Text('Per-course breakdown',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      ...courses.map((c) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text((c['course_title'] ?? 'Course').toString(),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${c['total_lessons'] ?? 0} lessons · '
                '${c['enrolled_students'] ?? 0} students · '
                '${c['total_completed_lessons'] ?? 0} completed',
              ),
              trailing: Text(
                '${_toInt(c['completion_percentage'])}%',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: AppColors.emerald),
              ),
            ),
          )),
    ];
  }
}

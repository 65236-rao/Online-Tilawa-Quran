import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../services/api/api_assignment_service.dart';
import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_quiz_service.dart';
import '../../widgets/notifications_sheet.dart';
import '../quran/surah_list_screen.dart';
import 'teacher_course_manager_screen.dart';
import '../../widgets/tilawa_ui.dart';
import 'teacher_assignment_manager_screen.dart';
import 'teacher_assignments_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_courses_screen.dart';
import 'teacher_lesson_manager_screen.dart';
import 'teacher_progress_screen.dart';
import 'teacher_quiz_screen.dart';
import 'teacher_results_screen.dart';
import 'teacher_students_screen.dart';


class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  String _name = 'Teacher';
  int _students = 0;
  int _courses = 0;
  int _pending = 0;
  int _quizzes = 0;
  List<Map<String, String>> _activities = [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final prefsToken = await ApiAuthService.instance.getCurrentToken();
      if (prefsToken == null || prefsToken.isEmpty) {
        throw StateError('Please sign in as a teacher first.');
      }

      final courses = await ApiTeacherCourseService.instance.getMine();
      final enrollments =
          await ApiEnrollmentService.instance.getEnrollmentsForTeacher();
      if (!mounted) return;

      final activeEnrollments = enrollments
          .where((e) => const {'approved', 'completed'}
              .contains((e['status'] ?? '').toString()))
          .toList();

      final studentIds = <dynamic>{};
      for (final e in activeEnrollments) {
        studentIds.add(e['student_id']);
      }

      var totalPending = 0;
      var totalQuizzes = 0;
      var activeCourseCount = 0;

      final classes = <Map<String, String>>[];
      for (final c in courses) {
        final cid = c['id'];
        if (cid == null) continue;
        final title = (c['title'] ?? '').toString();
        final level = (c['level'] ?? '').toString();
        if ((c['status'] ?? '').toString() == 'published') activeCourseCount++;

        classes.add({
          'title': title,
          'time': level.isEmpty ? 'Self-paced' : level,
          'students': '${c['student_count'] ?? 0} students',
          'icon': 'book',
        });

        try {
          final assignments =
              await ApiAssignmentService.instance.getForCourse(cid);
          for (final a in assignments) {
            final aid = (a['id'] as num?)?.toInt();
            if (aid == null) continue;
            try {
              final subs =
                  await ApiAssignmentService.instance.getSubmissions(aid);
              totalPending += subs
                  .where((s) => s['grade'] == null)
                  .length;
            } catch (_) {}
          }
        } catch (_) {}

        try {
          final quizzes =
              await ApiQuizService.instance.getForCourse(cid);
          totalQuizzes += quizzes.length;
        } catch (_) {}
      }

      final recent = activeEnrollments.toList()
        ..sort((a, b) => (b['enrolled_at'] ?? '')
            .toString()
            .compareTo((a['enrolled_at'] ?? '').toString()));

      final activities = <Map<String, String>>[];
      for (final e in recent.take(5)) {
        final name = (e['student_name'] ?? 'A student').toString();
        activities.add({
          'title': 'New enrollment',
          'subtitle': '$name joined ${e['course_title'] ?? 'a course'}',
          'time': _timeAgoStr((e['enrolled_at'] ?? '').toString()),
          'icon': 'event',
        });
      }

      setState(() {
        _courses = activeCourseCount;
        _students = studentIds.length;
        _pending = totalPending;
        _quizzes = totalQuizzes;
        _activities = activities;
        _loading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Teacher dashboard API load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  static String _timeAgoStr(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final d = DateTime.tryParse(dateStr);
      if (d == null) return '';
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} h ago';
      if (diff.inDays < 7) return '${diff.inDays} d ago';
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    } catch (_) {
      return '';
    }
  }

  void _open(Widget page) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => page))
      .then((_) => _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              _buildHeader(context),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_loadError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Column(
                    children: [
                      Text(
                        _loadError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      TextButton(
                        onPressed: _load,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                )
              else ...[
                _buildWelcomeCard(),
                const SizedBox(height: 20),
                const TSectionTitle('Your Overview'),
                _buildStatistics(),
                const SizedBox(height: 20),
                TSectionTitle(
                  'Recent Activity',
                  action: _activities.isEmpty ? null : 'Students',
                  onAction: () => _open(const TeacherStudentsScreen()),
                ),
                _buildRecentActivity(),
                const SizedBox(height: 20),
                const TSectionTitle('Workspace'),
                _buildWorkspace(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return FutureBuilder<String?>(
      future: ApiAuthService.instance.getCurrentName(),
      builder: (context, snap) {
        final name = (snap.data ?? '').trim();
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Teacher Portal',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name.isEmpty ? _name : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Material(
              color: Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => showNotificationsSheet(context),
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(
                    Icons.notifications_rounded,
                    color: AppColors.emerald,
                    size: 20,
                    semanticLabel: 'Notifications',
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.emerald,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TEACHER DASHBOARD',
            style: TextStyle(
              color: AppColors.gold,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _pending == 0
                ? 'All submissions are reviewed. Well done!'
                : 'You have $_pending submission${_pending == 1 ? '' : 's'} '
                      'waiting for review.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _open(const TeacherAssignmentsScreen()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.emeraldDark,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('Review now'),
              ),
              OutlinedButton.icon(
                onPressed: () => _open(const TeacherLessonManagerScreen()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New lesson'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, int value, String label, String caption,
      Widget page) {
    return Expanded(
      child: TCard(
        onTap: () => _open(page),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TIconBox(icon, size: 34),
            const SizedBox(height: 12),
            Text(
              '$value',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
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
      ),
    );
  }

  Widget _buildStatistics() {
    return Column(
      children: [
        Row(
          children: [
            _stat(Icons.groups_rounded, _students, 'Students',
                'Enrolled learners', const TeacherStudentsScreen()),
            const SizedBox(width: 12),
            _stat(Icons.school_rounded, _courses, 'Active Courses',
                'Currently teaching', const TeacherCoursesScreen()),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _stat(Icons.assignment_rounded, _pending, 'Assignments',
                'Awaiting review', const TeacherAssignmentsScreen()),
            const SizedBox(width: 12),
            _stat(Icons.help_outline_rounded, _quizzes, 'Quizzes',
                'Created by you', const TeacherQuizScreen()),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    if (_activities.isEmpty) {
      return const TCard(
        child: Text(
          'No recent activity yet.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      );
    }
    return Column(
      children: [
        for (final a in _activities.take(3)) ...[
          TCard(
            padding: const EdgeInsets.all(12),
            onTap: () => _open(const TeacherStudentsScreen()),
            child: Row(
              children: [
                const TIconBox(Icons.person_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a['subtitle'] ?? '',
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
                        [a['title'] ?? '', a['time'] ?? '']
                            .where((e) => e.isNotEmpty)
                            .join(' • '),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildWorkspace() {
    final items = <(IconData, String, Widget)>[
      (Icons.edit_note_rounded, 'Manage courses', const TeacherCourseManagerScreen()),
      (Icons.library_books_rounded, 'Lessons', const TeacherLessonManagerScreen()),
      (Icons.fact_check_rounded, 'Attendance', const TeacherAttendanceScreen()),
      (Icons.grading_rounded, 'Grading', const TeacherAssignmentManagerScreen()),
      (Icons.help_outline_rounded, 'Quizzes', const TeacherQuizScreen()),
      (Icons.leaderboard_rounded, 'Results', const TeacherResultsScreen()),
      (Icons.insights_rounded, 'Progress', const TeacherProgressScreen()),
      (Icons.menu_book_rounded, 'Quran', const SurahListScreen()),
    ];
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.82,
      children: [
        for (final it in items)
          TCard(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            onTap: () => _open(it.$3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TIconBox(it.$1, size: 36),
                const SizedBox(height: 8),
                Text(
                  it.$2,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}


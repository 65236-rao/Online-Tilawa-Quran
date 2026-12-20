import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/notifications_sheet.dart';

import 'teacher_assignment_manager_screen.dart';
import 'teacher_assignments_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_course_manager_screen.dart';
import 'teacher_courses_screen.dart';
import 'teacher_dashboard_screen.dart';
import 'teacher_lesson_manager_screen.dart';
import 'teacher_profile_screen.dart';
import 'teacher_progress_screen.dart';
import 'teacher_quiz_screen.dart';
import 'teacher_results_screen.dart';
import 'teacher_students_screen.dart';

class TeacherHubScreen extends StatelessWidget {
  const TeacherHubScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final items = <_HubItem>[
      _HubItem('Dashboard', Icons.dashboard, const TeacherDashboardScreen()),
      _HubItem('My Courses', Icons.menu_book, const TeacherCoursesScreen()),
      _HubItem(
        'Manage Courses',
        Icons.edit_note,
        const TeacherCourseManagerScreen(),
      ),
      _HubItem(
        'Assigned Course Lessons',
        Icons.library_books_outlined,
        const TeacherLessonManagerScreen(),
      ),
      _HubItem('Students', Icons.groups, const TeacherStudentsScreen()),
      _HubItem('Student Progress', Icons.analytics_outlined, const TeacherProgressScreen()),
      _HubItem('Attendance', Icons.fact_check, const TeacherAttendanceScreen()),
      _HubItem(
        'Assignments',
        Icons.assignment,
        const TeacherAssignmentsScreen(),
      ),
      _HubItem(
        'Assignments & Grading',
        Icons.grading,
        const TeacherAssignmentManagerScreen(),
      ),
      _HubItem('Quizzes', Icons.quiz, const TeacherQuizScreen()),
      _HubItem('Results', Icons.leaderboard_outlined, const TeacherResultsScreen()),
      _HubItem('Teacher Profile', Icons.badge, const TeacherProfileScreen()),
    ];

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: const Text('Teacher Workspace'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => showNotificationsSheet(context),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.emeraldDeep, AppColors.secondaryGreen],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TEACHER CONSOLE',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Manage learning with clarity',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.groups_rounded,
                          color: AppColors.gold,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 850 ? 3 : 2;

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.32,
                      ),
                      itemBuilder: (context, i) {
                        final item = items[i];

                        return Material(
                          color: AppColors.ivoryLight,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _open(context, item.screen),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppColors.paleYellow,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      item.icon,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.ink,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 18,
                                        color: AppColors.emerald,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HubItem {
  final String title;
  final IconData icon;
  final Widget screen;

  const _HubItem(this.title, this.icon, this.screen);
}

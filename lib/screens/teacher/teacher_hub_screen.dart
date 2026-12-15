import 'package:flutter/material.dart';

import 'teacher_assignment_manager_screen.dart';
import 'teacher_assignments_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_course_manager_screen.dart';
import 'teacher_courses_screen.dart';
import 'teacher_dashboard_screen.dart';
import 'teacher_profile_screen.dart';
import 'teacher_quiz_screen.dart';
import 'teacher_students_screen.dart';

/// Entry point that links the six existing teacher screens together.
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
      _HubItem('Students', Icons.groups, const TeacherStudentsScreen()),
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
      _HubItem('Teacher Profile', Icons.badge, const TeacherProfileScreen()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Teacher',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final item = items[i];
            return Card(
              child: ListTile(
                leading: Icon(item.icon),
                title: Text(item.title),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, item.screen),
              ),
            );
          },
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

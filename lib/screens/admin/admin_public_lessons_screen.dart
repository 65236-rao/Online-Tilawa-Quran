import 'package:flutter/material.dart';

import '../../services/api/api_teacher_course_service.dart';
import '../../theme/app_theme.dart';
import 'admin_courses_screen.dart';

class AdminPublicLessonsScreen extends StatelessWidget {
  const AdminPublicLessonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Public Lessons'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ApiTeacherCourseService.instance.getMine(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load courses: ${snapshot.error}'),
            );
          }
          final courses = snapshot.data!;
          if (courses.isEmpty) {
            return const Center(
              child: Text('No courses available. Create a course first.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: courses.length,
            itemBuilder: (context, index) {
              final course = courses[index];
              final id = (course['id'] as num).toInt();
              final title = (course['title'] ?? 'Untitled course').toString();
              final status = (course['status'] ?? 'draft').toString();
              final published = status == 'published';
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: Icon(
                    published ? Icons.public : Icons.schedule,
                    color: published ? AppColors.emerald : Colors.orange,
                  ),
                  title: Text(title),
                  subtitle: Text(
                    'Status: $status  •  Tap to manage lessons',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminCourseLessonsScreen(
                        courseId: id,
                        courseTitle: title,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

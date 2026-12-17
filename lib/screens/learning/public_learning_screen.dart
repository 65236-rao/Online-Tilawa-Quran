import 'package:flutter/material.dart';

import '../../services/api/api_courses_service.dart';
import '../../services/api/api_lesson_service.dart';
import '../../theme/app_theme.dart';

class PublicLearningScreen extends StatefulWidget {
  const PublicLearningScreen({super.key});

  @override
  State<PublicLearningScreen> createState() => _PublicLearningScreenState();
}

class _PublicLearningScreenState extends State<PublicLearningScreen> {
  List<Map<String, dynamic>> _lessons = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPublicLessons();
  }

  Future<void> _loadPublicLessons() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final courses = await ApiCoursesService.instance.getPublishedCourses();
      final allLessons = <Map<String, dynamic>>[];

      for (final course in courses) {
        final courseId = (course['id'] as num).toInt();
        try {
          final lessons = await ApiLessonService.instance.getLessons(courseId);
          for (final lesson in lessons) {
            allLessons.add({
              ...lesson,
              'course_title': course['title'],
              'course_id': courseId,
            });
          }
        } catch (_) {}
      }

      if (!mounted) return;

      setState(() {
        _lessons = allLessons;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(title: const Text('Free Introductory Lessons')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(title: const Text('Free Introductory Lessons')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text('Could not load free lessons: $_error',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadPublicLessons,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_lessons.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(title: const Text('Free Introductory Lessons')),
        body: const Center(
          child: Text(
            'Free lessons are being prepared. Please check back.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(title: const Text('Free Introductory Lessons')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _lessons.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final lesson = _lessons[index];
          return Card(
            color: Colors.white,
            child: ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text((lesson['title'] ?? '').toString()),
              subtitle: Text(
                (lesson['course_title'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: Text((lesson['title'] ?? '').toString()),
                  content: SizedBox(
                    width: 560,
                    child: SingleChildScrollView(
                      child: Text(
                        [
                          if ((lesson['description'] ?? '').toString().isNotEmpty)
                            lesson['description'].toString(),
                          if ((lesson['content'] ?? '').toString().isNotEmpty)
                            lesson['content'].toString(),
                        ].join('\n\n'),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

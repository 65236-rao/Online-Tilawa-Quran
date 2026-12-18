import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_lesson_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../theme/app_theme.dart';
import 'student_lesson_detail_screen.dart';
import 'student_progress_screen.dart';

class StudentMyCoursesScreen extends StatefulWidget {
  const StudentMyCoursesScreen({super.key});

  @override
  State<StudentMyCoursesScreen> createState() => _StudentMyCoursesScreenState();
}

class _StudentMyCoursesScreenState extends State<StudentMyCoursesScreen> {
  bool _loading = true;
  String? _message;
  List<Map<String, dynamic>> _items = [];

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
      final approved = enrollments
          .where((e) =>
              ['approved', 'enrolled', 'in_progress', 'completed']
                  .contains(e['status']) ||
              e['status'] == null)
          .toList();

      // Load progress from API
      Map<String, dynamic>? progressData;
      try {
        progressData = await apiProgressService.getMyProgress();
      } catch (e) {
        debugPrint('Failed to load progress: $e');
      }

      final items = <Map<String, dynamic>>[];
      for (final e in approved) {
        final courseId = e['course_id'];
        if (courseId == null) continue;

        try {
          final courseResp = await httpGetCourse(courseId);
          if (courseResp == null) continue;

          final lessons = await ApiLessonService.instance.getLessons(courseId);

          // Get progress for this course from API
          Map<String, dynamic>? courseProgress;
          if (progressData != null && progressData['courses'] != null) {
            final courses = progressData['courses'] as List<dynamic>;
            for (final c in courses) {
              if ((c['course_id'] as num).toInt() == courseId) {
                courseProgress = c as Map<String, dynamic>;
                break;
              }
            }
          }

          // Compute progress stats from courseProgress if available
          int completedLessons = 0;
          int totalLessons = lessons.length;
          double progressPercent = 0.0;
          Map<String, dynamic>? nextLesson;

          if (courseProgress != null) {
            final lessonsProgress = (courseProgress['lessons'] as List<dynamic>?) ?? [];
            totalLessons = lessonsProgress.isNotEmpty ? lessonsProgress.length : lessons.length;
            for (final l in lessonsProgress) {
              final status = (l['status'] ?? 'not_started').toString();
              if (status == 'completed') {
                completedLessons++;
              } else if (status == 'in_progress' && nextLesson == null) {
                nextLesson = l as Map<String, dynamic>;
              } else if (status == 'not_started' && nextLesson == null) {
                nextLesson = l as Map<String, dynamic>;
              }
            }
            progressPercent = totalLessons > 0 ? (completedLessons / totalLessons * 100) : 0.0;
          } else {
            // Fallback to enrollment progress
            progressPercent = (e['progress'] as num?)?.toDouble() ?? 0.0;
            completedLessons = (e['lessons_completed'] as num?)?.toInt() ?? 0;
          }

          items.add({
            'course': courseResp,
            'enrollment': e,
            'lessons': lessons,
            'progress': courseProgress,
            'completed_lessons': completedLessons,
            'total_lessons': totalLessons,
            'progress_percent': progressPercent,
            'next_lesson': nextLesson,
          });
        } catch (_) {
          continue;
        }
      }

      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _message = items.isEmpty
            ? 'You have not enrolled in any course yet. Open the Courses tab and tap Enroll.'
            : null;
      });
    } catch (error) {
      debugPrint('My Courses load failed: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = 'Could not load your courses. Pull down to try again.';
      });
    }
  }

  Future<Map<String, dynamic>?> httpGetCourse(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) return null;

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/courses/$courseId'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return Map<String, dynamic>.from(data['course']);
    }
    return null;
  }

  Future<void> _open(Map<String, dynamic> item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _EnrolledCourseScreen(item: item)),
    );
    _load();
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
          'My Courses',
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
                          final course = it['course'] as Map<String, dynamic>;
                          final lessons = it['lessons'] as List<Map<String, dynamic>>;

                          return Card(
                            child: InkWell(
                              onTap: () => _open(it),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (course['title'] ?? '').toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (course['teacher_name'] ?? '').toString(),
                            ),
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                              value: ((it['progress_percent'] as num?)?.toDouble() ?? 0.0) / 100.0,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${it['completed_lessons'] ?? 0} of ${it['total_lessons'] ?? lessons.length} lessons \u2022 ${((it['progress_percent'] as num?)?.toDouble() ?? 0.0).round()}%',
                            ),
                            const SizedBox(height: 10),
                            if (it['next_lesson'] != null)
                              OutlinedButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentLessonDetailScreen(lesson: it['next_lesson']),
                                  ),
                                ),
                                icon: const Icon(Icons.play_arrow),
                                label: Text('Continue: ${(it['next_lesson']['lesson_title'] ?? '').toString()}'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.emerald,
                                ),
                              ),
                          ],
                        ),
                      ),
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

class _EnrolledCourseScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  const _EnrolledCourseScreen({required this.item});

  @override
  State<_EnrolledCourseScreen> createState() => _EnrolledCourseScreenState();
}

class _EnrolledCourseScreenState extends State<_EnrolledCourseScreen> {
  late final Set<String> _done = {};

  String get _courseId => (widget.item['course'] as Map)['id'].toString();

  @override
  void initState() {
    super.initState();
    _loadProgressFromApi();
  }

  Future<void> _loadProgressFromApi() async {
    final courseId = int.tryParse(_courseId) ?? 0;
    if (courseId == 0) return;

    try {
      final progressData = await apiProgressService.getCourseProgress(courseId);
      if (!mounted) return;

      final lessons = progressData['lessons'] as List<dynamic>? ?? [];
      final done = <String>{};
      for (final l in lessons) {
        final status = (l['status'] ?? 'not_started').toString();
        if (status == 'completed') {
          done.add((l['lesson_id'] as num).toString());
        }
      }
      setState(() => _done.addAll(done));
    } catch (e) {
      debugPrint('Failed to load progress: $e');
    }
  }

  Future<void> _toggle(String lessonId, bool value) async {
    final before = Set<String>.of(_done);
    setState(() => value ? _done.add(lessonId) : _done.remove(lessonId));
    try {
      final courseId = int.tryParse(_courseId) ?? 0;
      final lessons = (widget.item['lessons'] as List).length;

      await httpCompleteEnrollment(courseId, _done.toList(), lessons);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _done
          ..clear()
          ..addAll(before);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your progress.')),
      );
    }
  }

  Future<void> httpCompleteEnrollment(int courseId, List<String> completed, int totalLessons) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) return;

    final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
    final enrollment = enrollments.firstWhere(
      (e) => e['course_id'] == courseId,
      orElse: () => <String, dynamic>{},
    );
    final enrollmentId = enrollment['id'];

    if (enrollmentId == null) return;

    final progress = completed.length / totalLessons;
    final response = await http
        .patch(
          Uri.parse('${ApiConfig.baseUrl}/api/enrollments/$enrollmentId/complete'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'lessons_completed': completed.length,
            'progress': progress,
            'status': completed.length >= totalLessons ? 'completed' : 'in_progress',
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (!(response.statusCode == 200 && data['success'] == true)) {
      throw Exception(data['message'] ?? 'Failed to update progress.');
    }
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave this course?'),
        content: const Text('Your progress in this course will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('api_token');
      if (token == null || token.isEmpty) return;

      final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
      final enrollment = enrollments.firstWhere(
        (e) => e['course_id'] == int.tryParse(_courseId),
        orElse: () => <String, dynamic>{},
      );
      final enrollmentId = enrollment['id'];

      if (enrollmentId == null) return;

      final response = await http
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/api/enrollments/$enrollmentId'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (!(response.statusCode == 200 && data['success'] == true)) {
        throw Exception(data['message'] ?? 'Failed to leave course.');
      }

      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not leave the course.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.item['course'] as Map<String, dynamic>;
    final lessons = widget.item['lessons'] as List<Map<String, dynamic>>;
    final completedLessons = (widget.item['completed_lessons'] as num?)?.toInt() ?? 0;
    final totalLessons = (widget.item['total_lessons'] as num?)?.toInt() ?? lessons.length;
    final progress = totalLessons > 0 ? completedLessons / totalLessons : 0.0;
    final progressPercent = (widget.item['progress_percent'] as num?)?.toDouble() ?? (progress * 100);
    final nextLesson = widget.item['next_lesson'] as Map<String, dynamic>?;

    Map<String, dynamic>? lastCompleted;
    if (nextLesson != null) {
      // If there's a next lesson, we don't show last completed
    } else if (completedLessons > 0 && lessons.isNotEmpty) {
      for (final lesson in lessons) {
        if (lesson['id'].toString() == nextLesson?['lesson_id']?.toString()) {
          // This is the next lesson, so previous was completed
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text((course['title'] ?? '').toString()),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'View Progress',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StudentProgressScreen(initialCourseId: int.tryParse(_courseId) ?? 0),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text((course['description'] ?? '').toString()),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: (progressPercent / 100).clamp(0.0, 1.0).toDouble()),
            const SizedBox(height: 6),
            Text('$completedLessons of $totalLessons lessons complete (${progressPercent.round()}%)'),
            const SizedBox(height: 16),
            if (nextLesson != null) ...[
              Card(
                color: AppColors.paleYellow,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.play_circle, color: AppColors.emerald),
                          const SizedBox(width: 8),
                          const Text(
                            'Continue Learning',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text((nextLesson['lesson_title'] ?? '').toString(), style: const TextStyle(fontSize: 15)),
                      Text((nextLesson['description'] ?? '').toString(), style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StudentLessonDetailScreen(lesson: nextLesson),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Resume Lesson'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.emerald,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (lastCompleted != null) ...[
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StudentLessonDetailScreen(lesson: lastCompleted!),
                  ),
                ),
                icon: const Icon(Icons.play_arrow),
                label: Text(
                  'Continue from ${(lastCompleted['title'] ?? 'last lesson')}',
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (lessons.isEmpty)
              const Text('The teacher has not added lessons yet.'),
            for (final l in lessons)
              Card(
                child: InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudentLessonDetailScreen(lesson: l),
                    ),
                  ),
                  child: CheckboxListTile(
                    value: _done.contains(l['id'].toString()),
                    onChanged: (v) => _toggle(l['id'].toString(), v ?? false),
                    title: Text((l['title'] ?? '').toString()),
                    subtitle: Text((l['description'] ?? '').toString()),
                    secondary: IconButton(
                      tooltip: 'Open lesson',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StudentLessonDetailScreen(lesson: l),
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_outlined),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _leave,
              icon: const Icon(Icons.exit_to_app),
              label: const Text('Leave course'),
            ),
          ],
        ),
      ),
    );
  }
}

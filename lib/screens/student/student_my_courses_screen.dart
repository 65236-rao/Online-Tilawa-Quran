import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_lesson_service.dart';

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

      final items = <Map<String, dynamic>>[];
      for (final e in approved) {
        final courseId = e['course_id'];
        if (courseId == null) continue;

        try {
          final courseResp = await httpGetCourse(courseId);
          if (courseResp == null) continue;

          final lessons = await ApiLessonService.instance.getLessons(courseId);

          items.add({
            'course': courseResp,
            'enrollment': e,
            'lessons': lessons,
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
                          final enrollment = it['enrollment'] as Map<String, dynamic>;
                          final lessons = it['lessons'] as List<Map<String, dynamic>>;

                          final progress = enrollment['progress'] as num? ?? 0.0;
                          final done = enrollment['lessons_completed'] as num? ?? 0;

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
                                      value: (progress as double).clamp(0.0, 1.0),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$done of ${lessons.length} lessons • ${(progress * 100).round()}%',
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

  void _openLesson(Map<String, dynamic> lesson) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text((lesson['title'] ?? '').toString()),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Text([
              if ((lesson['description'] ?? '').toString().isNotEmpty)
                lesson['description'].toString(),
              if ((lesson['content'] ?? '').toString().isNotEmpty)
                lesson['content'].toString(),
            ].join('\n\n')),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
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
    final progress = lessons.isEmpty ? 0.0 : _done.length / lessons.length;
    Map<String, dynamic>? lastCompleted;
    if (_done.isNotEmpty) {
      for (final lesson in lessons) {
        if (lesson['id'].toString() == _done.last) {
          lastCompleted = lesson;
          break;
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text((course['title'] ?? '').toString()),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text((course['description'] ?? '').toString()),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: progress.clamp(0.0, 1.0).toDouble()),
            const SizedBox(height: 6),
            Text('${_done.length} of ${lessons.length} lessons complete'),
            if (lastCompleted != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openLesson(lastCompleted!),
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
                child: CheckboxListTile(
                  value: _done.contains(l['id'].toString()),
                  onChanged: (v) => _toggle(l['id'].toString(), v ?? false),
                  title: Text((l['title'] ?? '').toString()),
                  subtitle: Text((l['description'] ?? '').toString()),
                  secondary: IconButton(
                    tooltip: 'Open lesson',
                    onPressed: () => _openLesson(l),
                    icon: const Icon(Icons.menu_book_outlined),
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

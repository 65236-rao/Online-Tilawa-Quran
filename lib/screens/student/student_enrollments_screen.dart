import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../services/api/api_enrollment_service.dart';
import 'student_lesson_detail_screen.dart';

class StudentEnrollmentsScreen extends StatefulWidget {
  const StudentEnrollmentsScreen({super.key});

  @override
  State<StudentEnrollmentsScreen> createState() => _StudentEnrollmentsScreenState();
}

class _StudentEnrollmentsScreenState extends State<StudentEnrollmentsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _enrollments = [];

  @override
  void initState() {
    super.initState();
    _loadEnrollments();
  }

  Future<void> _loadEnrollments() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();

      for (final e in enrollments) {
        final courseId = e['course_id'];
        if (courseId == null) continue;

        try {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('api_token');
          if (token == null || token.isEmpty) continue;

          final response = await http
              .get(
                Uri.parse('${ApiConfig.baseUrl}/api/courses/$courseId'),
                headers: {'Authorization': 'Bearer $token'},
              )
              .timeout(const Duration(seconds: 15));

          final data = jsonDecode(response.body);
          if (response.statusCode == 200 && data['success'] == true) {
            e['course'] = data['course'];
          }
        } catch (_) {
          e['course'] = null;
        }
      }

      if (!mounted) return;
      setState(() {
        _enrollments = enrollments;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _getStatusLabel(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'approved':
        return 'Approved';
      case 'enrolled':
        return 'Enrolled';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'rejected':
        return 'Rejected';
      default:
        return status?.toUpperCase() ?? 'Unknown';
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return const Color(0xFFB7791F);
      case 'approved':
      case 'enrolled':
      case 'in_progress':
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return Icons.hourglass_top_rounded;
      case 'approved':
      case 'enrolled':
        return Icons.check_circle_rounded;
      case 'in_progress':
        return Icons.play_circle_rounded;
      case 'completed':
        return Icons.verified_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      default:
        return Icons.info_rounded;
    }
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
          'My Enrollments',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _loadEnrollments,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _buildErrorState()
            : _enrollments.isEmpty
            ? _buildEmptyState()
            : RefreshIndicator(
                onRefresh: _loadEnrollments,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _enrollments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final e = _enrollments[index];
                    final status = (e['status'] ?? '').toString().toLowerCase();
                    final course = e['course'] as Map<String, dynamic>?;

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _getStatusIcon(status),
                                  color: _getStatusColor(status),
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _getStatusLabel(status),
                                        style: TextStyle(
                                          color: _getStatusColor(status),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (course != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          (course['title'] ?? '').toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        if (course['teacher_name'] != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            (course['teacher_name'] ?? '').toString(),
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (status == 'pending') ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3E2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFB7791F).withValues(alpha: 0.3),
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.info_outline, color: Color(0xFFB7791F), size: 18),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Your enrollment request is under review. Lessons will unlock after admin approval.',
                                        style: TextStyle(
                                          color: Color(0xFFB7791F),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (status == 'rejected') ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'This enrollment request was not approved.',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (['approved', 'enrolled', 'in_progress', 'completed']
                                .contains(status)) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () {
                                    if (course != null && course['id'] != null) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => StudentCourseLearningScreen(
                                            course: course,
                                            enrollment: e,
                                          ),
                                        ),
                                      ).then((_) => _loadEnrollments());
                                    }
                                  },
                                  icon: const Icon(Icons.menu_book_rounded),
                                  label: Text(
                                    status == 'completed'
                                        ? 'Review Course'
                                        : 'Continue Learning',
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No Enrollment Requests',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your enrollment requests will appear here.\nBrowse courses and tap Enroll to get started.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Could not load enrollments',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadEnrollments,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class StudentCourseLearningScreen extends StatefulWidget {
  final Map<String, dynamic> course;
  final Map<String, dynamic> enrollment;

  const StudentCourseLearningScreen({
    super.key,
    required this.course,
    required this.enrollment,
  });

  @override
  State<StudentCourseLearningScreen> createState() => _StudentCourseLearningScreenState();
}

class _StudentCourseLearningScreenState extends State<StudentCourseLearningScreen> {
  bool _lessonsLoading = true;
  String? _lessonsError;
  List<Map<String, dynamic>> _lessons = [];

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  Future<void> _loadLessons() async {
    final courseId = (widget.course['id'] as num).toInt();
    setState(() {
      _lessonsLoading = true;
      _lessonsError = null;
    });

    try {
      final lessons = await httpGetLessons(courseId);
      if (!mounted) return;
      setState(() {
        _lessons = lessons;
        _lessonsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lessonsError = e.toString().replaceFirst('Exception: ', '');
        _lessonsLoading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> httpGetLessons(int courseId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('api_token');
    if (token == null || token.isEmpty) throw Exception('Please log in.');

    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/lessons/course/$courseId'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 && data['success'] == true) {
      return (data['lessons'] as List)
          .map((l) => Map<String, dynamic>.from(l))
          .toList();
    }
    throw Exception(data['message'] ?? 'Failed to load lessons.');
  }

  @override
  Widget build(BuildContext context) {
    final courseTitle = (widget.course['title'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(courseTitle),
        actions: [
          IconButton(
            onPressed: _loadLessons,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _lessonsLoading
            ? const Center(child: CircularProgressIndicator())
            : _lessonsError != null
            ? _buildErrorState()
            : _lessons.isEmpty
            ? const Center(child: Text('No lessons available yet.'))
            : RefreshIndicator(
                onRefresh: _loadLessons,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: _lessons.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final lesson = _lessons[index];
                    return _LessonTile(lesson: lesson);
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(_lessonsError!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadLessons,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final Map<String, dynamic> lesson;

  const _LessonTile({required this.lesson});

  @override
  Widget build(BuildContext context) {
    final title = (lesson['title'] ?? '').toString();
    final description = (lesson['description'] ?? '').toString();
    final materials = (lesson['materials'] as List?) ?? [];

    return Card(
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentLessonDetailScreen(lesson: lesson),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5EFE8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(lesson['lesson_order'] as num?)?.toInt() ?? 1}'.padLeft(2, '0'),
                  style: const TextStyle(
                    color: Color(0xFF176B50),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: Color(0xFF176B50),
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                    if (materials.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: materials.map((m) {
                          final type = (m['type'] ?? '').toString();
                          return Chip(
                            label: Text(
                              type.toUpperCase(),
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                            avatar: Icon(_materialIcon(type), size: 12),
                            backgroundColor: const Color(0xFFE5EFE8),
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  IconData _materialIcon(String type) {
    switch (type) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'note':
        return Icons.note;
      case 'image':
        return Icons.image;
      case 'audio':
        return Icons.audiotrack;
      case 'video':
        return Icons.videocam;
      case 'link':
        return Icons.link;
      default:
        return Icons.insert_drive_file;
    }
  }
}
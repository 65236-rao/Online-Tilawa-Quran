import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api/api_lesson_service.dart';
import '../../services/api/api_profile_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../theme/app_theme.dart';
import 'student_lesson_detail_screen.dart';

class StudentProgressScreen extends StatefulWidget {
  final int? initialCourseId;
  const StudentProgressScreen({super.key, this.initialCourseId});

  @override
  State<StudentProgressScreen> createState() => _StudentProgressScreenState();
}

class _StudentProgressScreenState extends State<StudentProgressScreen> {
  bool _loading = true;
  Map<String, dynamic>? _progressData;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await apiProgressService.getMyProgress();
      if (!mounted) return;
      setState(() {
        _progressData = data;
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
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.ink,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'My Progress',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProgress,
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.emerald))
            : _error != null
                ? _buildError()
                : _buildProgressView(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 44, color: AppColors.muted),
            const SizedBox(height: 12),
            const Text(
              'Could not load your progress.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.ink),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadProgress,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emerald,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressView() {
    final courses = _progressData?['courses'] as List<dynamic>? ?? [];

    if (courses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.school_outlined, size: 64, color: AppColors.muted),
              const SizedBox(height: 16),
              const Text(
                'No enrolled courses yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.ink),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enroll in courses to track your progress here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }

    // Compute overall stats from courses data
    int totalLessons = 0;
    int completedLessons = 0;
    int totalCourses = courses.length;
    int completedCourses = 0;

    for (final course in courses) {
      final lessons = (course['lessons'] as List<dynamic>?) ?? [];
      totalLessons += lessons.length;
      for (final lesson in lessons) {
        if ((lesson['status'] ?? 'not_started') == 'completed') {
          completedLessons++;
        }
      }
      // Check if all lessons in this course are completed
      final courseCompleted = lessons.isNotEmpty && lessons.every((l) => (l['status'] ?? 'not_started') == 'completed');
      if (courseCompleted) completedCourses++;
    }

    return RefreshIndicator(
      onRefresh: _loadProgress,
      color: AppColors.emerald,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _buildOverallStats({
            'total_courses': totalCourses,
            'completed_courses': completedCourses,
            'total_lessons': totalLessons,
            'completed_lessons': completedLessons,
          }),
          const SizedBox(height: 24),
          const Text(
            'Course Progress',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          ...courses.map((course) => _CourseProgressCard(course: course as Map<String, dynamic>)).toList(),
        ],
      ),
    );
  }

  Widget _buildOverallStats(Map<String, dynamic> stats) {
    final totalCourses = (stats['total_courses'] as num?)?.toInt() ?? 0;
    final completedCourses = (stats['completed_courses'] as num?)?.toInt() ?? 0;
    final totalLessons = (stats['total_lessons'] as num?)?.toInt() ?? 0;
    final completedLessons = (stats['completed_lessons'] as num?)?.toInt() ?? 0;
    final overallPercent = totalLessons > 0 ? (completedLessons / totalLessons * 100).round() : 0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.emeraldDeep, AppColors.secondaryGreen],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OVERALL PROGRESS',
            style: TextStyle(
              color: AppColors.gold,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$overallPercent%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$completedLessons of $totalLessons lessons completed',
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: totalLessons > 0 ? completedLessons / totalLessons : 0,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _StatChip(icon: Icons.menu_book, label: '$totalCourses Courses'),
              _StatChip(icon: Icons.check_circle, label: '$completedCourses Completed'),
              _StatChip(icon: Icons.play_circle, label: '$completedLessons Lessons Done'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.gold, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _CourseProgressCard extends StatelessWidget {
  final Map<String, dynamic> course;

  const _CourseProgressCard({required this.course});

  Future<void> _openNextLesson(
      BuildContext context, Map<String, dynamic>? nextLesson) async {
    final courseId = (course['course_id'] as num?)?.toInt() ?? 0;
    final lessonId = (nextLesson?['lesson_id'] as num?)?.toInt();
    if (courseId == 0 || lessonId == null) return;

    try {
      final lessons = await ApiLessonService.instance.getLessons(courseId);
      Map<String, dynamic>? match;
      for (final l in lessons) {
        if ((l['id'] as num?)?.toInt() == lessonId) {
          match = l;
          break;
        }
      }
      if (!context.mounted) return;
      if (match != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentLessonDetailScreen(lesson: match!),
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _showCertificate(
      BuildContext context, String courseTitle, int lessonCount) async {
    String studentName = 'Student';
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = prefs.getString('api_user_id') ?? '';
      if (uid.isNotEmpty) {
        final profile = await ApiProfileService.instance.getProfile(uid);
        studentName = (profile['full_name'] ?? 'Student').toString();
      }
    } catch (_) {}

    if (!context.mounted) return;
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.workspace_premium,
                  color: AppColors.gold, size: 56),
              const SizedBox(height: 12),
              const Text(
                'TILAWA',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emerald,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Certificate of Completion',
                style: TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              const Text('This certifies that',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 6),
              Text(
                studentName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text('has successfully completed all',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 6),
              Text(
                '"$courseTitle"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 6),
              Text('$lessonCount lessons',
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Date', style: TextStyle(color: AppColors.muted)),
                  Text(dateStr,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final courseTitle = (course['course_title'] ?? 'Unknown Course').toString();
    final lessons = (course['lessons'] as List<dynamic>?) ?? [];

    int completedLessons = 0;
    int inProgressLessons = 0;
    Map<String, dynamic>? nextLesson;

    for (final lesson in lessons) {
      final status = (lesson['status'] ?? 'not_started').toString();
      if (status == 'completed') {
        completedLessons++;
      } else if (status == 'in_progress') {
        inProgressLessons++;
        // First in_progress lesson is the next one
        if (nextLesson == null) {
          nextLesson = lesson as Map<String, dynamic>;
        }
      } else if (nextLesson == null && status == 'not_started') {
        nextLesson = lesson as Map<String, dynamic>;
      }
    }

    final totalLessons = lessons.length;
    final progressPercent = totalLessons > 0 ? (completedLessons / totalLessons * 100) : 0.0;

    String status;
    if (totalLessons == 0) {
      status = 'not_started';
    } else if (completedLessons == totalLessons) {
      status = 'completed';
    } else if (inProgressLessons > 0 || completedLessons > 0) {
      status = 'in_progress';
    } else {
      status = 'not_started';
    }

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'completed':
        statusColor = AppColors.emerald;
        statusText = 'Completed';
        statusIcon = Icons.check_circle;
        break;
      case 'in_progress':
        statusColor = AppColors.gold;
        statusText = 'In Progress';
        statusIcon = Icons.play_circle;
        break;
      default:
        statusColor = AppColors.muted;
        statusText = 'Not Started';
        statusIcon = Icons.radio_button_unchecked;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F6EF),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(
                bottom: BorderSide(color: const Color(0xFFE8E5DA)),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    courseTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: progressPercent.clamp(0.0, 100.0) / 100.0,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: AppColors.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emerald),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${progressPercent.round()}%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$completedLessons of $totalLessons lessons completed',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                if (nextLesson != null && status != 'completed') ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.paleYellow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.play_circle, color: AppColors.emerald, size: 20),
                            const SizedBox(width: 8),
                            const Text(
                              'Next Lesson',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          (nextLesson['lesson_title'] ?? '').toString(),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _openNextLesson(context, nextLesson),
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            label: const Text('Continue Learning'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.emerald,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (status == 'completed') ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.emerald.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.celebration, color: AppColors.emerald),
                            SizedBox(width: 8),
                            Text(
                              'Course Completed!',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: AppColors.emerald,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () => _showCertificate(context, courseTitle, totalLessons),
                          icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                          label: const Text('View Certificate'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.emerald,
                            side: const BorderSide(color: AppColors.emerald),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
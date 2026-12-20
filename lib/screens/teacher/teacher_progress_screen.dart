import 'package:flutter/material.dart';

import '../../services/api/api_progress_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../theme/app_theme.dart';

class TeacherProgressScreen extends StatefulWidget {
  const TeacherProgressScreen({super.key});

  @override
  State<TeacherProgressScreen> createState() => _TeacherProgressScreenState();
}

class _TeacherProgressScreenState extends State<TeacherProgressScreen> {
  bool _loadingCourses = true;
  bool _loadingProgress = false;
  List<Map<String, dynamic>> _courses = [];
  Map<String, dynamic>? _selectedCourseProgress;
  int? _selectedCourseId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _loadingCourses = true;
      _error = null;
    });

    try {
      final courses = await ApiTeacherCourseService.instance.getMine();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _loadingCourses = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load courses: $e';
        _loadingCourses = false;
      });
    }
  }

  Future<void> _loadCourseProgress(int courseId) async {
    setState(() {
      _loadingProgress = true;
      _error = null;
      _selectedCourseId = courseId;
    });

    try {
      final data = await apiProgressService.getTeacherCourseProgress(courseId);
      if (!mounted) return;
      setState(() {
        _selectedCourseProgress = data;
        _loadingProgress = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load progress: $e';
        _loadingProgress = false;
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
        leading: (!Navigator.of(context).canPop() &&
                !(_selectedCourseId != null &&
                    MediaQuery.of(context).size.width < 700))
            ? null
            : IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_selectedCourseId != null &&
                MediaQuery.of(context).size.width < 700) {
              setState(() {
                _selectedCourseId = null;
                _selectedCourseProgress = null;
              });
              return;
            }
            Navigator.of(context).maybePop();
          },
        ),
        title: const Text(
          'Student Progress',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
        actions: [
          if (_selectedCourseId != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _loadCourseProgress(_selectedCourseId!),
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 700;
            if (narrow) {
              return _selectedCourseId == null
                  ? _buildCourseList(double.infinity)
                  : _buildDetail();
            }
            return Row(
              children: [
                _buildCourseList(320),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(child: _buildDetail()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDetail() {
    return _selectedCourseId == null
        ? _buildEmptyState()
        : _loadingProgress
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.emerald),
          )
        : _error != null
        ? _buildError()
        : _buildProgressView();
  }

  Widget _buildCourseList(double width) {
    return Container(
      width: width,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Select Course',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _loadingCourses
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.emerald),
                  )
                : _courses.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No courses found.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      final isSelected =
                          _selectedCourseId == (course['id'] as num?)?.toInt();
                      return Material(
                        color: Colors.transparent,
                        child: ListTile(
                          selected: isSelected,
                          selectedTileColor: AppColors.emerald.withValues(
                            alpha: 0.1,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: isSelected
                                ? AppColors.emerald
                                : AppColors.emerald.withValues(alpha: 0.15),
                            child: Icon(
                              Icons.menu_book,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.emerald,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            (course['title'] ?? 'Untitled').toString(),
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.emerald
                                  : AppColors.ink,
                            ),
                          ),
                          subtitle: Text(
                            (course['status'] ?? 'draft')
                                .toString()
                                .toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? AppColors.emerald
                                  : AppColors.muted,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle,
                                  color: AppColors.emerald,
                                )
                              : null,
                          onTap: () => _loadCourseProgress(
                            (course['id'] as num).toInt(),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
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
            const Icon(
              Icons.analytics_outlined,
              size: 64,
              color: AppColors.muted,
            ),
            const SizedBox(height: 16),
            const Text(
              'Select a Course',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose a course from the sidebar to view student progress.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 15),
            ),
          ],
        ),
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
            const Icon(Icons.cloud_off_outlined, size: 44, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Could not load progress data.',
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
              onPressed: () => _loadCourseProgress(_selectedCourseId!),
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
    // The progress endpoint returns course_id but no embedded course object;
    // resolve the title from the already-loaded course list.
    Map<String, dynamic>? course =
        _selectedCourseProgress?['course'] as Map<String, dynamic>?;
    if (course == null) {
      final match = _courses.firstWhere(
        (c) => (c['id'] as num?)?.toInt() == _selectedCourseId,
        orElse: () => <String, dynamic>{},
      );
      if (match.isNotEmpty) course = match;
    }
    final students =
        _selectedCourseProgress?['students'] as List<dynamic>? ?? [];
    final totalStudents =
        (_selectedCourseProgress?['total_students'] as num?)?.toInt() ?? 0;
    final avgCompletion =
        (_selectedCourseProgress?['average_completion_percentage'] as num?)
            ?.toDouble() ??
        0.0;

    if (course == null) {
      return _buildEmptyState();
    }

    final courseTitle = (course['title'] ?? 'Unknown Course').toString();

    // Calculate stats from students data
    int completedStudents = 0;
    int inProgressStudents = 0;
    for (final student in students) {
      final progress =
          (student['completion_percentage'] as num?)?.toDouble() ?? 0.0;
      if (progress >= 100) {
        completedStudents++;
      } else if (progress > 0) {
        inProgressStudents++;
      }
    }

    return Column(
      children: [
        // Course Header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.emeraldDeep, AppColors.secondaryGreen],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                courseTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Track student progress in this course',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _TeacherStatCard(
                    label: 'Students',
                    value: '$totalStudents',
                    icon: Icons.school_outlined,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  _TeacherStatCard(
                    label: 'Completed',
                    value: '$completedStudents',
                    icon: Icons.check_circle_outlined,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 8),
                  _TeacherStatCard(
                    label: 'In Progress',
                    value: '$inProgressStudents',
                    icon: Icons.play_circle_outlined,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 8),
                  _TeacherStatCard(
                    label: 'Avg Progress',
                    value: '${avgCompletion.round()}%',
                    icon: Icons.trending_up_outlined,
                    color: Colors.white,
                  ),
                ],
              ),
            ],
          ),
        ),
        // Students List
        Expanded(
          child: students.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 64,
                          color: AppColors.muted,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No enrolled students yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Students will appear here once they enroll.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: students.length,
                  itemBuilder: (context, index) {
                    final student = students[index] as Map<String, dynamic>;
                    return _StudentProgressTile(student: student);
                  },
                ),
        ),
      ],
    );
  }
}

class _TeacherStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _TeacherStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color.withValues(alpha: 0.8),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentProgressTile extends StatelessWidget {
  final Map<String, dynamic> student;

  const _StudentProgressTile({required this.student});

  @override
  Widget build(BuildContext context) {
    final studentName = (student['student_name'] ?? 'Unknown').toString();
    final studentEmail = (student['student_email'] ?? '').toString();
    final progressPercent =
        (student['completion_percentage'] as num?)?.toDouble() ?? 0.0;
    final completedLessons =
        (student['completed_lessons'] as num?)?.toInt() ?? 0;
    final totalLessons = (student['total_lessons'] as num?)?.toInt() ?? 0;
    final enrollmentStatus = (student['enrollment_status'] ?? 'pending')
        .toString();

    Color statusColor;
    String statusText;
    IconData statusIcon;

    final lessonState = enrollmentStatus != 'approved'
        ? enrollmentStatus
        : totalLessons > 0 && completedLessons >= totalLessons
            ? 'completed'
            : progressPercent > 0 ||
                    ((student['in_progress_lessons'] as num?) ?? 0) > 0
                ? 'in_progress'
                : 'not_started';

    switch (lessonState) {
      case 'completed':
        statusColor = AppColors.emerald;
        statusText = 'Completed';
        statusIcon = Icons.check_circle;
        break;
      case 'in_progress':
      case 'enrolled':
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.emerald.withValues(alpha: 0.15),
                child: Text(
                  studentName.isNotEmpty ? studentName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppColors.emerald,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      studentName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    if (studentEmail.isNotEmpty)
                      Text(
                        studentEmail,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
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
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progressPercent.clamp(0.0, 100.0) / 100.0,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.emerald,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${progressPercent.round()}%',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '$completedLessons of $totalLessons lessons',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (enrollmentStatus != 'pending') ...[
                const SizedBox(width: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    enrollmentStatus.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

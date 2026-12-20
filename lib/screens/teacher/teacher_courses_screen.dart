import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../services/firebase/fb.dart';
import '../../widgets/tilawa_ui.dart';
import 'teacher_course_manager_screen.dart';

class TeacherCoursesScreen extends StatefulWidget {
  const TeacherCoursesScreen({super.key});

  @override
  State<TeacherCoursesScreen> createState() => _TeacherCoursesScreenState();
}

class _TeacherCoursesScreenState extends State<TeacherCoursesScreen> {
  bool _loading = true;
  String? _loadError;
  List<Map<String, dynamic>> _courses = [];

  @override
  void initState() {
    super.initState();
    _loadLive();
  }

  Future<void> _loadLive() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final rows = await ApiTeacherCourseService.instance.getMine();
      if (!mounted) return;
      setState(() {
        _courses = rows;
        _loading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Teacher courses API load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _manage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TeacherCourseManagerScreen(),
      ),
    );
    if (mounted) _loadLive();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadLive,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              TPageHeader(
                'Your Courses',
                subtitle: 'The courses you are teaching.',
                showBack: Navigator.of(context).canPop(),
                trailing: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Material(
                    color: AppColors.emerald,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _manage,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.add,
                          color: Colors.white,
                          semanticLabel: 'Create course',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_loadError != null)
                _buildLoadError()
              else if (_courses.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildEmptyState(),
                )
              else
                for (final c in _courses)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: _courseTile(c),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _courseTile(Map<String, dynamic> c) {
    final status = (c['status'] ?? 'draft').toString();
    final level = (c['level'] ?? '').toString();
    final students = Fb.toInt(c['student_count']);
    final lessons = Fb.toInt(c['lesson_count']);
    final Widget chip = status == 'published'
        ? const TChip('Published')
        : status == 'pending'
        ? TChip.warning('Pending')
        : TChip(
            '${status[0].toUpperCase()}${status.substring(1)}',
            background: AppColors.border,
            color: AppColors.ink,
          );
    return TCard(
      onTap: () => _showCourseDetails(context, c),
      child: Column(
        children: [
          Row(
            children: [
              const TIconBox(
                Icons.menu_book_rounded,
                size: 48,
                background: AppColors.emerald,
                color: AppColors.goldSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (c['title'] ?? 'Course').toString(),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (level.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${level[0].toUpperCase()}${level.substring(1)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              chip,
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.groups_rounded, size: 16, color: AppColors.muted),
              const SizedBox(width: 6),
              Text(
                '$students student${students == 1 ? '' : 's'}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(width: 18),
              const Icon(Icons.play_arrow_rounded,
                  size: 16, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(
                '$lessons lesson${lessons == 1 ? '' : 's'}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const Spacer(),
              InkWell(
                onTap: () => _showCourseDetails(context, c),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        'Manage',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(Icons.chevron_right,
                          size: 18, color: AppColors.ink),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: Column(
      children: [
        const Icon(Icons.menu_book_outlined, color: AppColors.muted, size: 42),
        const SizedBox(height: 12),
        const Text(
          'No courses are assigned to your account.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _loadLive,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh'),
        ),
      ],
    ),
  );

  Widget _buildLoadError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.muted, size: 42),
          const SizedBox(height: 12),
          Text(
            'Could not load assigned courses.\n$_loadError',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadLive,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  void _showCourseDetails(BuildContext context, Map<String, dynamic> course) {
    final progress = (course['progress'] as num?)?.toDouble() ?? 0.0;
    final studentCount = course['student_count'] as int? ?? 0;
    final lessonCount = course['lesson_count'] as int? ?? 0;
    final completedLessons = course['completed_lessons'] as int? ?? 0;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.ivory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          (course['title'] ?? 'Course').toString(),
          style: const TextStyle(color: AppColors.emerald, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (course['description'] ?? '').toString(),
                style: const TextStyle(color: AppColors.ink, height: 1.5),
              ),
              const SizedBox(height: 16),
              Text(
                'Enrolled students: $studentCount',
                style: const TextStyle(
                  color: AppColors.emerald,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Lessons: $completedLessons of $lessonCount',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Text(
                'Course progress: ${(progress * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.emerald,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.emerald),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close', style: TextStyle(color: AppColors.emerald)),
          ),
        ],
      ),
    );
  }
}

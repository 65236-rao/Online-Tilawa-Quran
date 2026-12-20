import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_lesson_service.dart';
import '../../widgets/course_card.dart';
import '../../widgets/section_title.dart';

class CourseDetailsScreen extends StatefulWidget {
  final Course course;

  const CourseDetailsScreen({super.key, required this.course});

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  Course get course => widget.course;

  String? _enrollmentStatus;
  String? _enrollmentError;

  bool _checkingEnrollment = true;
  bool _isEnrolling = false;
  bool _lessonsLoading = false;

  String? _lessonsError;
  List<Map<String, dynamic>> _serverLessons = [];

  int get _lessonCount =>
      _serverLessons.isNotEmpty ? _serverLessons.length : course.lessonCount;

  int? get _courseId {
    if (course.id == null) return null;
    return int.tryParse(course.id!);
  }

  @override
  void initState() {
    super.initState();
    _loadEnrollmentStatus();
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _loadEnrollmentStatus() async {
    if (!mounted) return;

    setState(() {
      _checkingEnrollment = true;
      _enrollmentError = null;
    });

    try {
      final courseId = _courseId;
      if (courseId == null) {
        if (!mounted) return;
        setState(() {
          _enrollmentStatus = null;
          _checkingEnrollment = false;
        });
        return;
      }

      final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
      final enrollment = enrollments.firstWhere(
        (e) => (e['course_id'] as num).toInt() == courseId,
        orElse: () => <String, dynamic>{},
      );

      if (!mounted) return;

      final status = enrollment.isNotEmpty
          ? (enrollment['status'] ?? 'approved').toString().toLowerCase()
          : null;

      setState(() {
        _enrollmentStatus = status;
        _checkingEnrollment = false;
      });

      if ([
        'approved',
        'enrolled',
        'in_progress',
        'completed',
      ].contains(_enrollmentStatus)) {
        await _loadLessons();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _enrollmentError = e.toString().replaceFirst('Exception: ', '');
        _checkingEnrollment = false;
      });
    }
  }

  Future<void> _loadLessons() async {
    final courseId = _courseId;
    if (courseId == null) return;

    setState(() {
      _lessonsLoading = true;
      _lessonsError = null;
    });

    try {
      final lessons = await ApiLessonService.instance.getLessons(courseId);

      if (!mounted) return;

      setState(() {
        _serverLessons = lessons;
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

  Future<void> _enroll(BuildContext context) async {
    if (_isEnrolling) return;

    final courseId = _courseId;
    if (courseId == null) {
      _showMessage(context, 'Course ID is missing.');
      return;
    }

    setState(() {
      _isEnrolling = true;
    });

    try {
      await ApiEnrollmentService.instance.enroll(courseId);

      if (!mounted) return;
      _showMessage(
        context,
        'Enrollment request submitted. Lessons unlock after admin approval.',
      );

      await _loadEnrollmentStatus();
    } catch (e) {
      if (mounted && context.mounted) {
        _showMessage(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isEnrolling = false;
        });
      }
    }
  }

  Widget _buildEnrollmentAction(BuildContext context) {
    if (_checkingEnrollment || _isEnrolling) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: CircularProgressIndicator(color: appEmerald),
        ),
      );
    }

    if (_enrollmentError != null) {
      return Column(
        children: [
          Text(
            _enrollmentError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _loadEnrollmentStatus,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      );
    }

    if (_enrollmentStatus != null) {
      final status = _enrollmentStatus!;

      final statusInfo = switch (status) {
        'pending' => (
          'Enrollment Pending',
          'Your request is waiting for admin approval.',
          Icons.hourglass_top_rounded,
          const Color(0xFFB7791F),
        ),
        'approved' => (
          'Enrollment Approved',
          'Your enrollment has been approved. You can start learning.',
          Icons.check_circle_rounded,
          appEmerald,
        ),
        'rejected' => (
          'Enrollment Rejected',
          'Your enrollment request was not approved.',
          Icons.cancel_rounded,
          Colors.red,
        ),
        'completed' => (
          'Course Completed',
          'You have completed this course.',
          Icons.verified_rounded,
          appEmerald,
        ),
        _ => (
          'Enrollment Status: $status',
          'Your enrollment status is available.',
          Icons.info_rounded,
          appEmerald,
        ),
      };

      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE8E5DA)),
            ),
            child: Row(
              children: [
                Icon(statusInfo.$3, color: statusInfo.$4, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusInfo.$1,
                        style: const TextStyle(
                          color: appInk,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        statusInfo.$2,
                        style: const TextStyle(
                          color: appMuted,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (status == 'rejected') ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _enroll(context),
              icon: const Icon(Icons.refresh),
              label: const Text('Request enrollment again'),
            ),
          ],
        ],
      );
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => _enroll(context),
        icon: const Icon(Icons.menu_book_rounded),
        label: const Text('Enroll in This Course'),
        style: FilledButton.styleFrom(
          backgroundColor: appEmerald,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appCream,
      appBar: AppBar(
        backgroundColor: appCream,
        foregroundColor: appInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Course Details',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _buildHero(),
              const SizedBox(height: 12),
              _buildInstructor(),
              const SizedBox(height: 12),
              const SectionTitle(title: 'What You Will Learn'),
              const SizedBox(height: 10),
              _buildOutcomes(),
              const SizedBox(height: 20),
              SectionTitle(
                title: 'Course Curriculum',
                actionText: '$_lessonCount lessons',
              ),
              const SizedBox(height: 10),
              _buildCurriculum(context),
              const SizedBox(height: 24),
              _buildLearningTip(),
              const SizedBox(height: 24),
              _buildEnrollmentAction(context),
              const SizedBox(height: 12),
              const Text(
                'Your learning journey starts with one lesson.',
                textAlign: TextAlign.center,
                style: TextStyle(color: appMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    final level = course.level.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appEmerald,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: appGold,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              level.isEmpty
                  ? course.category
                  : '${level[0].toUpperCase()}${level.substring(1)}',
              style: const TextStyle(
                color: AppColors.emeraldDark,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            course.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (course.description.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              course.description,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.play_arrow_rounded, color: appGold, size: 14),
              const SizedBox(width: 4),
              Text(
                '$_lessonCount lessons',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.schedule_rounded, color: appGold, size: 14),
              const SizedBox(width: 4),
              Text(
                course.duration,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInstructor() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE5EFE8),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: appEmerald,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Instructor',
                  style: TextStyle(
                    color: appInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  course.instructor,
                  style: const TextStyle(color: appMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutcomes() {
    final outcomes = course.objectives
        .split(RegExp(r'[\n;]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (outcomes.isEmpty) {
      outcomes.addAll([
        'Build a regular Quran learning routine.',
        'Study topics through structured lessons.',
        'Review lessons as you progress.',
      ]);
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E5DA)),
      ),
      child: Column(
        children: outcomes.map((outcome) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: appEmerald,
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    outcome,
                    style: const TextStyle(
                      color: appInk,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCurriculum(BuildContext context) {
    final canViewLessons = [
      'approved',
      'enrolled',
      'in_progress',
      'completed',
    ].contains(_enrollmentStatus);

    if (!canViewLessons) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE8E5DA)),
        ),
        child: const Column(
          children: [
            Icon(Icons.lock_outline, color: appEmerald, size: 34),
            SizedBox(height: 10),
            Text(
              'Lessons unlock after enrollment approval.',
              textAlign: TextAlign.center,
              style: TextStyle(color: appInk, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }

    if (_lessonsLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(color: appEmerald),
        ),
      );
    }

    if (_lessonsError != null) {
      return Column(
        children: [
          Text(
            _lessonsError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _loadLessons,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      );
    }

    if (_serverLessons.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No lessons available yet.'),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E5DA)),
      ),
      child: Column(
        children: List.generate(_serverLessons.length, (index) {
          final lesson = _serverLessons[index];
          final title = lesson['title']?.toString() ?? 'Lesson';
          final description = lesson['description']?.toString() ?? '';
          final content = lesson['content']?.toString() ?? '';

          final lessonText = [
            if (description.isNotEmpty) description,
            if (content.isNotEmpty) content,
          ].join('\n\n');

          return Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                leading: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EFE8),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    '${index + 1}'.padLeft(2, '0'),
                    style: const TextStyle(
                      color: appEmerald,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  title,
                  style: const TextStyle(
                    color: appInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'Tap to open lesson',
                    style: TextStyle(color: appMuted, fontSize: 12),
                  ),
                ),
                trailing: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: appEmerald,
                ),
                onTap: () {
                  showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text(title),
                      content: SingleChildScrollView(
                        child: Text(
                          lessonText.isEmpty
                              ? 'Lesson content will be added soon.'
                              : lessonText,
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
                },
              ),
              if (index < _serverLessons.length - 1)
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFEAE8DF),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildLearningTip() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EBDD),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DFC9)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: appEmerald, size: 23),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A little consistency goes a long way',
                  style: TextStyle(
                    color: appInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Set aside regular time for learning and review '
                  'each lesson before moving forward.',
                  style: TextStyle(color: appMuted, fontSize: 13, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


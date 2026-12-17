import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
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
      String? status;
      final enrollment = await Backend.instance.enrollments.getForCourse(
        course.id!,
      );
      status = enrollment == null
          ? null
          : (enrollment['status'] ?? 'approved').toString().toLowerCase();

      if (!mounted) return;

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
    if (course.id == null) return;

    setState(() {
      _lessonsLoading = true;
      _lessonsError = null;
    });

    try {
      final lessons = await Backend.instance.courses.publishedLessons(
        course.id!,
      );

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

    if (course.id == null) {
      _showMessage(context, 'Course ID is missing.');
      return;
    }

    setState(() {
      _isEnrolling = true;
    });

    try {
      final message = await _enrollInFirestore();

      if (!mounted) return;

      if (!context.mounted) return;
      _showMessage(
        context,
        message,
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

  Future<String> _enrollInFirestore() async {
    await Backend.instance.enrollments.enroll(course.id!);
    return 'Enrollment request submitted. Lessons unlock after admin approval.';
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
              const SizedBox(height: 28),
              const SectionTitle(
                title: 'Your Instructor',
                subtitle: 'Learn with guidance and consistency',
              ),
              const SizedBox(height: 14),
              _buildInstructor(),
              const SizedBox(height: 28),
              const SectionTitle(
                title: 'What You Will Learn',
                subtitle: 'Build your knowledge one lesson at a time',
              ),
              const SizedBox(height: 14),
              _buildOutcomes(),
              const SizedBox(height: 28),
              SectionTitle(
                title: 'Course Curriculum',
                subtitle: '$_lessonCount lessons to explore',
              ),
              const SizedBox(height: 14),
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
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [appEmerald, Color(0xFF194637)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: appEmerald.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: appGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: appGold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  course.category.toUpperCase(),
                  style: const TextStyle(
                    color: appGold,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.auto_awesome_rounded, color: appGold),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(course.icon, color: appGold, size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            course.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            course.description,
            style: const TextStyle(
              color: Color(0xFFE0EBE4),
              fontSize: 14,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  icon: Icons.play_lesson_rounded,
                  value: '$_lessonCount lessons',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroStat(
                  icon: Icons.schedule_rounded,
                  value: course.duration,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInstructor() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E5DA)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFE5EFE8),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: appEmerald,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.instructor,
                  style: const TextStyle(
                    color: appInk,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Guidance for your Quran learning journey.',
                  style: TextStyle(color: appMuted, fontSize: 13, height: 1.5),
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
          final objectives = lesson['learningObjectives']?.toString() ?? '';
          final arabicText = lesson['arabicText']?.toString() ?? '';
          final translation = lesson['translation']?.toString() ?? '';
          final examples = lesson['examples']?.toString() ?? '';
          final exercises = lesson['exercises']?.toString() ?? '';
          final materials = (lesson['materials'] as List? ?? const [])
              .map((item) => item.toString())
              .join('\n');
          final videoUrl = lesson['videoUrl']?.toString() ?? '';

          final lessonText = [
            if (description.isNotEmpty) description,
            if (content.isNotEmpty) content,
            if (objectives.isNotEmpty) 'Learning objectives:\n$objectives',
            if (arabicText.isNotEmpty) 'Arabic text:\n$arabicText',
            if (translation.isNotEmpty) 'Translation or gloss:\n$translation',
            if (examples.isNotEmpty) 'Examples:\n$examples',
            if (exercises.isNotEmpty) 'Practice:\n$exercises',
            if (materials.isNotEmpty) 'Materials:\n$materials',
            if (videoUrl.isNotEmpty) 'Video: $videoUrl',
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

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String value;

  const _HeroStat({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: appGold, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

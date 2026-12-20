
import 'package:flutter/material.dart';

import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_lesson_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';
import '../courses/courses_screen.dart';
import 'student_lesson_detail_screen.dart';
import 'student_progress_screen.dart';
import '../../services/api/api_courses_service.dart';

class StudentMyCoursesScreen extends StatefulWidget {
  /// True when shown as the Courses tab (no back button).
  final bool asTab;
  const StudentMyCoursesScreen({super.key, this.asTab = false});

  @override
  State<StudentMyCoursesScreen> createState() => _StudentMyCoursesScreenState();
}

class _StudentMyCoursesScreenState extends State<StudentMyCoursesScreen> {
  bool _loading = true;
  String? _message;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _requests = [];
  int _tab = 0;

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
      final requests = enrollments
          .where((e) => e['status'] == 'pending' || e['status'] == 'rejected')
          .toList();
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
          int? nextLessonId;

          if (courseProgress != null) {
            final lessonsProgress = (courseProgress['lessons'] as List<dynamic>?) ?? [];
            totalLessons = lessonsProgress.isNotEmpty ? lessonsProgress.length : lessons.length;
            for (final l in lessonsProgress) {
              final status = (l['status'] ?? 'not_started').toString();
              if (status == 'completed') {
                completedLessons++;
              } else if (nextLessonId == null &&
                  (status == 'in_progress' || status == 'not_started')) {
                nextLessonId = (l['lesson_id'] as num?)?.toInt();
              }
            }
            progressPercent = totalLessons > 0 ? (completedLessons / totalLessons * 100) : 0.0;
          } else {
            // Fallback to enrollment progress
            progressPercent = (e['progress'] as num?)?.toDouble() ?? 0.0;
            completedLessons = (e['lessons_completed'] as num?)?.toInt() ?? 0;
          }

          // Resolve the progress entry to the full lesson map so the detail
          // screen receives id/title/description/content.
          Map<String, dynamic>? nextLesson;
          if (nextLessonId != null) {
            for (final l in lessons) {
              if ((l['id'] as num?)?.toInt() == nextLessonId) {
                nextLesson = l;
                break;
              }
            }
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
        _requests = requests;
        _loading = false;
        _message = null;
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
    return ApiCoursesService.instance.getCourse(courseId);
  }

  Future<void> _open(Map<String, dynamic> item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _EnrolledCourseScreen(item: item)),
    );
    _load();
  }

  void _explore() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const CoursesScreen()))
      .then((_) => _load());

  Future<void> _continue(Map<String, dynamic> it) async {
    if (it['next_lesson'] == null) return _open(it);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentLessonDetailScreen(lesson: it['next_lesson']),
      ),
    );
    if (mounted) _load();
  }

  double _pct(Map<String, dynamic> it) =>
      ((it['progress_percent'] as num?)?.toDouble() ?? 0.0) / 100.0;

  Widget _courseCard(Map<String, dynamic> it) {
    final course = it['course'] as Map<String, dynamic>;
    final level = (course['level'] ?? '').toString();
    final teacher = (course['teacher_name'] ?? '').toString();
    final sub = [
      if (teacher.isNotEmpty) teacher,
      if (level.isNotEmpty) '${level[0].toUpperCase()}${level.substring(1)}',
    ].join(' • ');
    final next = it['next_lesson'] as Map?;
    return TCard(
      onTap: () => _open(it),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TIconBox(
                Icons.menu_book_rounded,
                background: AppColors.emerald,
                color: AppColors.goldSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (course['title'] ?? '').toString(),
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TProgress(_pct(it)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${it['completed_lessons'] ?? 0} of ${it['total_lessons'] ?? 0} lessons complete',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ),
              if (next != null)
                InkWell(
                  onTap: () => _continue(it),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Continue →',
                      style: TextStyle(
                        color: AppColors.emerald,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _requestCard(Map<String, dynamic> e) {
    final pending = e['status'] == 'pending';
    return TCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const TIconBox(Icons.school_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (e['course_title'] ?? e['title'] ?? 'Course').toString(),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pending
                      ? 'Waiting for admin approval'
                      : 'Request was not approved',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          pending ? TChip.warning('Pending') : TChip.danger('Rejected'),
        ],
      ),
    );
  }

  Widget _emptyText(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.muted),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final inProgress = _items.where((it) => _pct(it) < 1).toList();
    final completed = _items.where((it) => _pct(it) >= 1).toList();
    final List<Widget> list;
    if (_tab == 0) {
      list = inProgress.isEmpty
          ? [
              _emptyText(
                _items.isEmpty
                    ? 'You have not joined any course yet.'
                    : 'All your courses are complete. Mashallah!',
              ),
            ]
          : [for (final it in inProgress) _courseCard(it)];
    } else if (_tab == 1) {
      list = completed.isEmpty
          ? [_emptyText('No completed courses yet.')]
          : [for (final it in completed) _courseCard(it)];
    } else {
      list = _requests.isEmpty
          ? [_emptyText('No pending course requests.')]
          : [for (final e in _requests) _requestCard(e)];
    }

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              TPageHeader(
                'My Courses',
                subtitle: 'Courses you are enrolled in.',
                showBack: !widget.asTab,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: TPillTabs(
                  labels: [
                    'In progress',
                    'Completed',
                    if (_requests.isEmpty)
                      'Requests'
                    else
                      'Requests (${_requests.length})',
                  ],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_message != null) _emptyText(_message!),
                      for (final w in list) ...[w, const SizedBox(height: 12)],
                      TCard(
                        color: AppColors.paleGreen,
                        borderColor: AppColors.paleGreen,
                        onTap: _explore,
                        padding: const EdgeInsets.all(14),
                        child: const Row(
                          children: [
                            TIconBox(
                              Icons.add,
                              background: AppColors.emerald,
                              color: Colors.white,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Explore more courses',
                                    style: TextStyle(
                                      color: AppColors.emerald,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Request to join a new course',
                                    style: TextStyle(
                                      color: AppColors.emerald,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, color: AppColors.emerald),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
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

  Future<void> _openLesson(Map<String, dynamic> lesson) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StudentLessonDetailScreen(lesson: lesson)),
    );
    if (!mounted) return;
    setState(_done.clear);
    await _loadProgressFromApi();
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
      final id = int.tryParse(lessonId);
      if (id == null) throw Exception('Invalid lesson id');
      await apiProgressService.updateProgress(
        lessonId: id,
        status: value ? 'completed' : 'not_started',
      );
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
      final enrollments = await ApiEnrollmentService.instance.getMyEnrollments();
      final enrollment = enrollments.firstWhere(
        (e) => e['course_id'] == int.tryParse(_courseId),
        orElse: () => <String, dynamic>{},
      );
      final enrollmentId = enrollment['id'];

      if (enrollmentId == null) return;

      await ApiEnrollmentService.instance
          .leave((enrollmentId as num).toInt());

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
                        onPressed: () => _openLesson(nextLesson),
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
            ],
            const SizedBox(height: 12),
            if (lessons.isEmpty)
              const Text('The teacher has not added lessons yet.'),
            for (final l in lessons)
              Card(
                child: InkWell(
                  onTap: () => _openLesson(l),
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

import 'package:flutter/material.dart';

import '../../services/api/api_admin_enrollment_service.dart';
import '../../services/api/api_admin_user_service.dart';
import '../../services/api/api_auth_service.dart';
import '../../services/api/api_course_request_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';
import '../../widgets/notifications_sheet.dart';
import 'admin_public_lessons_screen.dart';
import 'admin_activity_tab.dart';
import 'admin_courses_screen.dart';
import 'admin_progress_detail_screen.dart';
import '../../services/api/api_profile_service.dart';

/// Safely coerces API values that may arrive as int, double, numeric String, or null.
num _toNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

int _toInt(dynamic v) => _toNum(v).toInt();
double _toDouble(dynamic v) => _toNum(v).toDouble();

/// Admin "Overview" tab (Figma "Admin · Dashboard").
class AdminEnrollmentsScreen extends StatelessWidget {
  const AdminEnrollmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(child: AdminOverviewTab()),
    );
  }
}

/// Wraps an admin tab widget in its own page with a back button.
class AdminPage extends StatelessWidget {
  final String title;
  final Widget child;
  const AdminPage({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ivory,
    appBar: AppBar(title: Text(title)),
    body: child,
  );
}

/// Admin "Approvals" tab: enrollments, course requests and teacher accounts.
class AdminApprovalsScreen extends StatelessWidget {
  const AdminApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.ivory,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TPageHeader(
                'Approvals',
                subtitle:
                    'Review course enrollments, course requests and teachers.',
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.paleGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  labelColor: AppColors.emerald,
                  unselectedLabelColor: AppColors.muted,
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  tabs: const [
                    Tab(height: 36, text: 'Enrollments'),
                    Tab(height: 36, text: 'Courses'),
                    Tab(height: 36, text: 'Teachers'),
                  ],
                ),
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    AdminEnrollmentsTab(),
                    AdminCourseRequestsTab(),
                    AdminUsersTab(role: 'teacher'),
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

/// Admin "Progress" tab (Figma "Admin · Student Progress").
class AdminProgressScreen extends StatefulWidget {
  const AdminProgressScreen({super.key});

  @override
  State<AdminProgressScreen> createState() => _AdminProgressScreenState();
}

class _AdminProgressScreenState extends State<AdminProgressScreen> {
  Map<String, dynamic>? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await apiProgressService.getAdminOverview();
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final overview = (d?['overview'] as Map?) ?? const {};
    final courses = List<Map<String, dynamic>>.from(
      ((d?['courses'] as List?) ?? const []).map(
        (e) => (e as Map).cast<String, dynamic>(),
      ),
    );
    final students = List<Map<String, dynamic>>.from(
      ((d?['students'] as List?) ?? const []).map(
        (e) => (e as Map).cast<String, dynamic>(),
      ),
    );
    final withEnrolled = courses
        .where((c) => _toInt(c['enrolled_students']) > 0)
        .toList();
    final avg = withEnrolled.isEmpty
        ? 0
        : withEnrolled.fold<double>(
                0,
                (s, c) => s + _toDouble(c['completion_percentage']),
              ) /
              withEnrolled.length;

    Widget stat(String value, String label, {Color color = Colors.white}) =>
        Expanded(
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        );

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const TPageHeader(
                'Progress',
                subtitle: 'Track every learner across all courses.',
              ),
              if (d == null && _error == null)
                const Padding(
                  padding: EdgeInsets.only(top: 80),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(_error!, textAlign: TextAlign.center),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: AppColors.emerald,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            stat('${avg.round()}%', 'Avg completion'),
                            stat(
                              '${_toInt(overview['total_completed'])}',
                              'Lessons done',
                            ),
                            stat(
                              '${_toInt(overview['total_students_with_progress'])}',
                              'Active learners',
                              color: AppColors.gold,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const TSectionTitle('Courses'),
                      if (courses.isEmpty)
                        const Text(
                          'No courses yet.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      for (final c in courses) ...[
                        TCard(
                          padding: const EdgeInsets.all(14),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (c['title'] ?? 'Course').toString(),
                                          style: const TextStyle(
                                            color: AppColors.ink,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${_toInt(c['enrolled_students'])} students • '
                                          '${_toInt(c['total_lessons'])} lessons',
                                          style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TProgress(
                                _toDouble(c['completion_percentage']) / 100,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (students.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const TSectionTitle('Learners'),
                        for (final st in students) ...[
                          TCard(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.paleGreen,
                                  child: Text(
                                    _initials(
                                      (st['student_name'] ?? '').toString(),
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.emerald,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (st['student_name'] ?? 'Student')
                                            .toString(),
                                        style: const TextStyle(
                                          color: AppColors.ink,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_toInt(st['completed_lessons'])} lessons done • '
                                        '${_toInt(st['in_progress_lessons'])} in progress',
                                        style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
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

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

// OVERVIEW

class AdminOverviewTab extends StatefulWidget {
  const AdminOverviewTab({super.key});

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  late Future<_AdminSummary> _summary;
  Map<String, dynamic>? _progressStats;

  @override
  void initState() {
    super.initState();
    _summary = _loadSummary();
    _loadProgressStats();
  }

  Future<void> _loadProgressStats() async {
    try {
      final data = await apiProgressService.getAdminOverview();
      if (!mounted) return;
      setState(() {
        _progressStats = data;
      });
    } catch (e) {
      debugPrint('Failed to load progress stats: $e');
    }
  }

  void _openProgressDetail(BuildContext context, String metric) {
    final stats = _progressStats;
    if (stats == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminProgressDetailScreen(metric: metric, data: stats),
      ),
    );
  }

  List<Widget> _buildProgressStatsWidgets() {
    if (_progressStats == null) return [];

    final overview = _progressStats!['overview'] as Map<String, dynamic>? ?? {};
    final courses = _progressStats!['courses'] as List<dynamic>? ?? [];

    final totalCompleted = _toInt(overview['total_completed']);
    final totalInProgress = _toInt(overview['total_in_progress']);
    final totalRecords = _toInt(overview['total_progress_records']);
    final totalStudentsWithProgress = _toInt(overview['total_students_with_progress']);
    final totalCoursesWithProgress = _toInt(overview['total_courses_with_progress']);

    // Calculate average completion from courses data
    double avgCompletion = 0;
    if (courses.isNotEmpty) {
      double sum = 0;
      for (final course in courses) {
        sum += _toDouble(course['completion_percentage']);
      }
      avgCompletion = sum / courses.length;
    }

    return [
      const SizedBox(height: 18),
      const Text(
        'Learning Progress Overview',
        style: TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 720 ? 4 : 2;

          return GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: [
              _AdminMetric(
                title: 'Students with Progress',
                value: '$totalStudentsWithProgress',
                icon: Icons.school_outlined,
                color: AppColors.emerald,
                onTap: () => _openProgressDetail(context, 'students'),
              ),
              _AdminMetric(
                title: 'Courses with Progress',
                value: '$totalCoursesWithProgress',
                icon: Icons.menu_book_outlined,
                color: AppColors.secondaryGreen,
                onTap: () => _openProgressDetail(context, 'courses'),
              ),
              _AdminMetric(
                title: 'Completed Lessons',
                value: '$totalCompleted',
                icon: Icons.check_circle_outlined,
                color: AppColors.emerald,
                onTap: () => _openProgressDetail(context, 'completed'),
              ),
              _AdminMetric(
                title: 'In Progress',
                value: '$totalInProgress',
                icon: Icons.play_circle_outlined,
                color: AppColors.gold,
                onTap: () => _openProgressDetail(context, 'in_progress'),
              ),
              _AdminMetric(
                title: 'Total Records',
                value: '$totalRecords',
                icon: Icons.analytics_outlined,
                color: AppColors.secondaryGreen,
                onTap: () => _openProgressDetail(context, 'records'),
              ),
              _AdminMetric(
                title: 'Avg Completion',
                value: '${avgCompletion.round()}%',
                icon: Icons.trending_up_outlined,
                color: AppColors.gold,
                onTap: () => _openProgressDetail(context, 'avg'),
              ),
            ],
          );
        },
      ),
    ];
  }

  Future<_AdminSummary> _loadSummary() async {
    final users = await ApiAdminUserService.instance.getAllUsers();
    final enrollments = await ApiAdminEnrollmentService.instance.getAllEnrollments();
    final courses = await ApiTeacherCourseService.instance.getMine();

    int studentCount = 0;
    int teacherCount = 0;
    int pendingUsers = 0;
    for (final u in users) {
      final role = (u['role'] ?? '').toString();
      final status = (u['status'] ?? '').toString();
      if (role == 'student') studentCount++;
      if (role == 'teacher') teacherCount++;
      if (status == 'pending') pendingUsers++;
    }

    int pendingEnrollments = 0;
    for (final e in enrollments) {
      if ((e['status'] ?? '').toString() == 'pending') pendingEnrollments++;
    }

    int courseCount = courses.length;
    int publishedCount = 0;
    for (final c in courses) {
      if ((c['status'] ?? '').toString() == 'published') publishedCount++;
    }

    return _AdminSummary(
      studentCount: studentCount,
      teacherCount: teacherCount,
      pendingUsers: pendingUsers,
      courseCount: courseCount,
      publishedCourseCount: publishedCount,
      lessonCount: 0,
      pendingLessons: 0,
      enrollmentCount: enrollments.length,
      pendingFirestoreEnrollments: pendingEnrollments,
      legacyEnrollmentRequests: null,
      legacyCourseProposals: null,
      legacyError: null,
    );
  }

  Future<void> _refresh() async {
    final refreshed = _loadSummary();
    setState(() => _summary = refreshed);
    try {
      await refreshed;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AdminSummary>(
      future: _summary,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 44),
                  const SizedBox(height: 12),
                  const Text(
                    'Could not load the admin overview.',
                    textAlign: TextAlign.center,
                  ),
                  if (snapshot.hasError) ...[
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final summary = snapshot.data!;
        void push(String title, Widget child) => Navigator.of(context)
            .push(
              MaterialPageRoute<void>(
                builder: (_) => AdminPage(title: title, child: child),
              ),
            )
            .then((_) => _refresh());

        Widget stat(IconData icon, int value, String label, String caption,
                VoidCallback onTap) =>
            Expanded(
              child: TCard(
                onTap: onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TIconBox(icon, size: 34),
                    const SizedBox(height: 12),
                    Text(
                      '$value',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );

        Widget link(IconData icon, String title, String subtitle,
                VoidCallback onTap) =>
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TCard(
                padding: const EdgeInsets.all(12),
                onTap: onTap,
                child: Row(
                  children: [
                    TIconBox(icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
              ),
            );

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Console',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Overview',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => showNotificationsSheet(context),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(
                          Icons.notifications_rounded,
                          color: AppColors.emerald,
                          size: 20,
                          semanticLabel: 'Notifications',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  stat(
                    Icons.school_rounded,
                    summary.studentCount,
                    'Students',
                    'Registered learners',
                    () => push('Students', const AdminUsersTab(role: 'student')),
                  ),
                  const SizedBox(width: 12),
                  stat(
                    Icons.groups_rounded,
                    summary.teacherCount,
                    'Teachers',
                    summary.pendingUsers == 0
                        ? 'All reviewed'
                        : '${summary.pendingUsers} awaiting approval',
                    () => push('Teachers', const AdminUsersTab(role: 'teacher')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  stat(
                    Icons.menu_book_rounded,
                    summary.courseCount,
                    'Courses',
                    '${summary.publishedCourseCount} published',
                    () => push('Courses', const AdminCoursesScreen()),
                  ),
                  const SizedBox(width: 12),
                  stat(
                    Icons.hourglass_bottom_rounded,
                    summary.pendingFirestoreEnrollments,
                    'Requests',
                    'Enrollment requests',
                    () => push('Enrollments', const AdminEnrollmentsTab()),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const TSectionTitle('Manage'),
              link(Icons.school_rounded, 'Students', 'View, edit and approve students',
                  () => push('Students', const AdminUsersTab(role: 'student'))),
              link(Icons.groups_rounded, 'Teachers', 'Approve and manage teachers',
                  () => push('Teachers', const AdminUsersTab(role: 'teacher'))),
              link(Icons.playlist_add_check_rounded, 'Enrollments',
                  '${summary.enrollmentCount} total, ${summary.pendingFirestoreEnrollments} pending',
                  () => push('Enrollments', const AdminEnrollmentsTab())),
              link(Icons.library_add_check_rounded, 'Course requests',
                  'Courses teachers asked to publish',
                  () => push('Course requests', const AdminCourseRequestsTab())),
              link(Icons.campaign_rounded, 'Announcements & activity',
                  'Send a broadcast and see the activity log',
                  () => push('Announcements & Activity', const AdminActivityTab())),
              link(Icons.public_rounded, 'Public lessons',
                  'Free lessons anyone can open',
                  () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AdminPublicLessonsScreen(),
                        ),
                      )),
              ..._buildProgressStatsWidgets(),
            ],
          ),
        );
      },
    );
  }
}

class _AdminSummary {
  final int studentCount;
  final int teacherCount;
  final int pendingUsers;
  final int courseCount;
  final int publishedCourseCount;
  final int lessonCount;
  final int pendingLessons;
  final int enrollmentCount;
  final int pendingFirestoreEnrollments;
  final int? legacyEnrollmentRequests;
  final int? legacyCourseProposals;
  final String? legacyError;

  const _AdminSummary({
    required this.studentCount,
    required this.teacherCount,
    required this.pendingUsers,
    required this.courseCount,
    required this.publishedCourseCount,
    required this.lessonCount,
    required this.pendingLessons,
    required this.enrollmentCount,
    required this.pendingFirestoreEnrollments,
    required this.legacyEnrollmentRequests,
    required this.legacyCourseProposals,
    required this.legacyError,
  });
}

class _AdminMetric extends StatefulWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _AdminMetric({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  State<_AdminMetric> createState() => _AdminMetricState();
}

class _AdminMetricState extends State<_AdminMetric> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isClickable = widget.onTap != null;
    return MouseRegion(
      cursor: isClickable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: isClickable ? (_) => setState(() => _hovered = true) : null,
      onExit: isClickable ? (_) => setState(() => _hovered = false) : null,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.goldSoft : AppColors.ivoryLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered ? AppColors.emerald : AppColors.border,
              width: _hovered ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(widget.icon, color: widget.color, size: 28),
              const SizedBox(height: 4),
              Text(
                widget.value,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// STUDENTS AND TEACHERS MANAGEMENT

class AdminUsersTab extends StatefulWidget {
  final String role;

  const AdminUsersTab({super.key, required this.role});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  List<Map<String, dynamic>> users = [];
  bool isLoading = true;
  String? errorMessage;
  String _search = '';
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  Future<void> loadUsers() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final all = await ApiAdminUserService.instance.getAllUsers();

      if (!mounted) return;

      setState(() {
        users = all
            .where((u) => (u['role'] ?? '').toString() == widget.role)
            .toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> changeStatus(Map<String, dynamic> user, String status) async {
    final uid = user['id'];
    if (uid == null) return;

    final action = status == 'active'
        ? 'Activate'
        : status == 'rejected'
        ? 'Reject'
        : 'Deactivate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$action Account?'),
        content: Text('Do you want to $action ${user['full_name'] ?? user['email']} account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final int userId = int.tryParse(uid.toString()) ?? 0;
      await ApiAdminUserService.instance.updateUserStatus(
        userId: userId,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Account status updated to $status.')),
      );

      await loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not update account: $e')));
    }
  }

  Future<void> _viewUserDetails(BuildContext context, Map<String, dynamic> user) async {
    final uid = user['id'];
    if (uid == null) return;

    try {
      final token = await ApiAuthService.instance.getCurrentToken();
      if (token == null || token.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in again.')),
        );
        return;
      }

      final u = await ApiProfileService.instance.getProfile('$uid');
      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('${u['full_name'] ?? 'User'} Details'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailRow(icon: Icons.person, label: 'Name', value: (u['full_name'] ?? '').toString()),
                _DetailRow(icon: Icons.email, label: 'Email', value: (u['email'] ?? '').toString()),
                _DetailRow(icon: Icons.work_outline, label: 'Role', value: (u['role'] ?? '').toString()),
                _DetailRow(icon: Icons.lock_outline, label: 'Status', value: (u['status'] ?? '').toString()),
                _DetailRow(icon: Icons.access_time, label: 'Created', value: (u['created_at'] ?? '').toString()),
              ],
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
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load user details: $e')),
      );
    }
  }

  Future<void> _editUser(BuildContext context, Map<String, dynamic> user) async {
    final uid = user['id'];
    if (uid == null) return;

    final nameController = TextEditingController(text: (user['full_name'] ?? '').toString());
    final emailController = TextEditingController(text: (user['email'] ?? '').toString());
    String newRole = (user['role'] ?? '').toString();
    String newStatus = (user['status'] ?? '').toString();

    final isAdmin = await ApiAuthService.instance.getCurrentRole() == 'admin';

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit User'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Full name'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Email address'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => v == null || !v.contains('@') ? 'Valid email required' : null,
                    ),
                    if (isAdmin) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: newRole,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: ['student', 'teacher', 'admin']
                            .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                            .toList(),
                        onChanged: (v) => newRole = v!,
                      ),
                    ],
                    if (isAdmin) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: newStatus,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: ['active', 'inactive', 'pending']
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) => newStatus = v!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    emailController.dispose();

    if (result != true || !context.mounted) return;

    try {
      await ApiAdminUserService.instance.updateUser(
        userId: int.tryParse(uid.toString()) ?? 0,
        fullName: nameController.text.trim(),
        email: emailController.text.trim(),
        role: isAdmin ? newRole : null,
        status: isAdmin ? newStatus : null,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User updated successfully.')),
      );
      await loadUsers();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update user: $e')),
      );
    }
  }

  Future<void> _addUser() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add ${widget.role == 'student' ? 'Student' : 'Teacher'}'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email address'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => v == null || !v.contains('@')
                        ? 'Valid email required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: (v) => v == null || v.length < 6
                        ? 'At least 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmController,
                    decoration:
                        const InputDecoration(labelText: 'Confirm password'),
                    obscureText: true,
                    validator: (v) => v != passwordController.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();

    if (result != true || !mounted) return;

    try {
      await ApiAdminUserService.instance.createUser(
        fullName: nameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text,
        role: widget.role,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.role == 'student' ? 'Student' : 'Teacher'} account created.',
          ),
        ),
      );
      await loadUsers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create account: $e')),
      );
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final uid = user['id'];
    if (uid == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Account?'),
        content: Text(
          'Permanently delete ${user['full_name'] ?? 'this user'} '
          '(${user['email'] ?? ''})?\n\n'
          'This removes the account and all related enrollments, progress, '
          'quiz attempts, submissions and attendance records. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await ApiAdminUserService.instance.deleteUser(
        userId: int.tryParse(uid.toString()) ?? 0,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted.')),
      );
      await loadUsers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete account: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = widget.role == 'student';
    final title = isStudent ? 'Students' : 'Teachers';

    final query = _search.trim().toLowerCase();
    final filtered = users.where((u) {
      if (_statusFilter != 'all' &&
          (u['status'] ?? '').toString() != _statusFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return (u['full_name'] ?? '').toString().toLowerCase().contains(query) ||
          (u['email'] ?? '').toString().toLowerCase().contains(query);
    }).toList();

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 45, color: Colors.red),
              const SizedBox(height: 12),
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: loadUsers,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadUsers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Manage $title (${filtered.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _addUser,
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: Text('Add ${isStudent ? 'Student' : 'Teacher'}'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: loadUsers,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by name or email…',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () => setState(() => _search = ''),
                    ),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['all', 'active', 'pending', 'inactive'].map((s) {
              final selected = _statusFilter == s;
              return ChoiceChip(
                label: Text(s[0].toUpperCase() + s.substring(1)),
                selected: selected,
                onSelected: (_) => setState(() => _statusFilter = s),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(
                children: [
                  Icon(
                    isStudent ? Icons.school_outlined : Icons.person_outlined,
                    size: 60,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text(users.isEmpty ? 'No $title found.' : 'No matches for your search.'),
                ],
              ),
            ),
          ...filtered.map((user) {
            final name = (user['full_name'] ?? 'Unknown').toString();
            final email = (user['email'] ?? '').toString();
            final status = (user['status'] ?? 'pending').toString();
            final isActive = status == 'active';

            return InkWell(
              onTap: () => _viewUserDetails(context, user),
              borderRadius: BorderRadius.circular(12),
              child: Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.teal.shade50,
                            child: Icon(
                              isStudent ? Icons.school : Icons.person,
                              color: Colors.teal,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  email,
                                  style: TextStyle(color: Colors.grey.shade700),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            tooltip: 'Edit user',
                            onPressed: () => _editUser(context, user),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                size: 20, color: Colors.red),
                            tooltip: 'Delete user',
                            onPressed: () => _deleteUser(user),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          const Text('Status:'),
                          Chip(
                            label: Text(status.toUpperCase()),
                            backgroundColor: isActive
                                ? Colors.green.shade100
                                : status == 'rejected'
                                ? Colors.red.shade100
                                : Colors.orange.shade100,
                          ),
                          if (status == 'pending' ||
                              status == 'active' ||
                              status == 'inactive')
                            TextButton(
                              onPressed: () => changeStatus(
                                user,
                                status == 'pending'
                                    ? 'active'
                                    : status == 'active'
                                    ? 'inactive'
                                    : 'active',
                              ),
                              child: Text(
                                status == 'pending'
                                    ? 'Approve'
                                    : status == 'active'
                                    ? 'Deactivate'
                                    : 'Activate',
                                style: TextStyle(
                                  color: status == 'active'
                                      ? Colors.red
                                      : Colors.green,
                                ),
                              ),
                            ),
                          if (status == 'pending')
                            TextButton(
                              onPressed: () => changeStatus(user, 'rejected'),
                              child: const Text(
                                'Reject',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ENROLLMENT MANAGEMENT

class AdminEnrollmentsTab extends StatefulWidget {
  const AdminEnrollmentsTab({super.key});

  @override
  State<AdminEnrollmentsTab> createState() => _AdminEnrollmentsTabState();
}

class _AdminEnrollmentsTabState extends State<AdminEnrollmentsTab> {
  List<Map<String, dynamic>> enrollments = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadEnrollments();
  }

  Future<void> loadEnrollments() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final all = await ApiAdminEnrollmentService.instance.getAllEnrollments();

      if (!mounted) return;

      setState(() {
        enrollments = all;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _review(int id, String status) async {
    try {
      await ApiAdminEnrollmentService.instance.updateStatus(
        enrollmentId: id,
        status: status,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enrollment $status.')));
      await loadEnrollments();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update enrollment: $error')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'completed':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text('Could not load enrollments: $errorMessage',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: loadEnrollments,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (enrollments.isEmpty) {
      return const Center(child: Text('No enrollments found.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: enrollments.length,
      itemBuilder: (context, index) {
        final enrollment = enrollments[index];
        final studentId = (enrollment['student_id'] ?? '').toString();
        final courseId = (enrollment['course_id'] ?? '').toString();
        final status = (enrollment['status'] ?? 'pending').toString();

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(child: Icon(Icons.person)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (enrollment['student_name'] ?? studentId).toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if ((enrollment['student_email'] ?? '').toString().isNotEmpty)
                            Text((enrollment['student_email'] ?? '').toString()),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(
                        status.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      backgroundColor: _statusColor(status),
                    ),
                  ],
                ),
                const Divider(height: 28),
                Text(
                  (enrollment['course_title'] ?? courseId).toString(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (status == 'pending') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _review(int.tryParse(enrollment['id'].toString()) ?? 0, 'approved'),
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _review(int.tryParse(enrollment['id'].toString()) ?? 0, 'rejected'),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// COURSE REQUEST APPROVAL MANAGEMENT

class AdminCourseRequestsTab extends StatefulWidget {
  const AdminCourseRequestsTab({super.key});

  @override
  State<AdminCourseRequestsTab> createState() => _AdminCourseRequestsTabState();
}

class _AdminCourseRequestsTabState extends State<AdminCourseRequestsTab> {
  List<Map<String, dynamic>> requests = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadRequests();
  }

  Future<void> loadRequests() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final all = await ApiCourseRequestService.instance.getAllRequests();

      if (!mounted) return;

      setState(() {
        requests = all;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _review(int id, String status) async {
    try {
      await ApiCourseRequestService.instance.updateStatus(
        requestId: id,
        status: status,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Course request $status.')));
      await loadRequests();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update request: $error')),
      );
    }
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 45, color: Colors.red),
              const SizedBox(height: 12),
              Text('Could not load course requests: $errorMessage',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: loadRequests,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (requests.isEmpty) {
      return const Center(child: Text('No course requests found.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        final id = int.tryParse(request['id'].toString()) ?? 0;
        final title = (request['title'] ?? 'Untitled Course').toString();
        final description = (request['description'] ?? '').toString();
        final level = (request['level'] ?? '').toString();
        final teacher = (request['teacher_name'] ?? 'Unknown Teacher').toString();
        final status = (request['status'] ?? 'pending').toString();
        final isPending = status == 'pending';

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(child: Icon(Icons.menu_book)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        status.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      backgroundColor: statusColor(status),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Text(
                  'Teacher: $teacher',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (level.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Level: $level'),
                ],
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(description),
                ],
                if (isPending) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _review(id, 'approved'),
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _review(id, 'rejected'),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
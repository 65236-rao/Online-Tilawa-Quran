import 'package:flutter/material.dart';

import '../../services/api/api_admin_enrollment_service.dart';
import '../../services/api/api_admin_user_service.dart';
import '../../services/api/api_course_request_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../theme/app_theme.dart';
import 'admin_courses_screen.dart';

class AdminEnrollmentsScreen extends StatelessWidget {
  const AdminEnrollmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(
          title: const Text('Administration'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.space_dashboard_outlined), text: 'Overview'),
              Tab(icon: Icon(Icons.school), text: 'Students'),
              Tab(icon: Icon(Icons.person_outline), text: 'Teachers'),
              Tab(icon: Icon(Icons.assignment), text: 'Enrollments'),
              Tab(icon: Icon(Icons.library_add_check), text: 'Course Requests'),
              Tab(icon: Icon(Icons.menu_book), text: 'Courses & Lessons'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AdminOverviewTab(),
            AdminUsersTab(role: 'student'),
            AdminUsersTab(role: 'teacher'),
            AdminEnrollmentsTab(),
            AdminCourseRequestsTab(),
            AdminCoursesScreen(),
          ],
        ),
      ),
    );
  }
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

  List<Widget> _buildProgressStatsWidgets() {
    if (_progressStats == null) return [];

    final overview = _progressStats!['overview'] as Map<String, dynamic>? ?? {};
    final courses = _progressStats!['courses'] as List<dynamic>? ?? [];

    final totalCompleted = (overview['total_completed'] as num?)?.toInt() ?? 0;
    final totalInProgress = (overview['total_in_progress'] as num?)?.toInt() ?? 0;
    final totalRecords = (overview['total_progress_records'] as num?)?.toInt() ?? 0;
    final totalStudentsWithProgress = (overview['total_students_with_progress'] as num?)?.toInt() ?? 0;
    final totalCoursesWithProgress = (overview['total_courses_with_progress'] as num?)?.toInt() ?? 0;

    // Calculate average completion from courses data
    double avgCompletion = 0;
    if (courses.isNotEmpty) {
      double sum = 0;
      for (final course in courses) {
        sum += ((course['completion_percentage'] as num?)?.toDouble() ?? 0.0);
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
            childAspectRatio: 1.5,
            children: [
              _AdminMetric(
                title: 'Students with Progress',
                value: '$totalStudentsWithProgress',
                icon: Icons.school_outlined,
                color: AppColors.emerald,
              ),
              _AdminMetric(
                title: 'Courses with Progress',
                value: '$totalCoursesWithProgress',
                icon: Icons.menu_book_outlined,
                color: AppColors.secondaryGreen,
              ),
              _AdminMetric(
                title: 'Completed Lessons',
                value: '$totalCompleted',
                icon: Icons.check_circle_outlined,
                color: AppColors.emerald,
              ),
              _AdminMetric(
                title: 'In Progress',
                value: '$totalInProgress',
                icon: Icons.play_circle_outlined,
                color: AppColors.gold,
              ),
              _AdminMetric(
                title: 'Total Records',
                value: '$totalRecords',
                icon: Icons.analytics_outlined,
                color: AppColors.secondaryGreen,
              ),
              _AdminMetric(
                title: 'Avg Completion',
                value: '${avgCompletion.round()}%',
                icon: Icons.trending_up_outlined,
                color: AppColors.gold,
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

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.emeraldDeep, AppColors.secondaryGreen],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TILAWA PLATFORM',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Operations overview',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Review real account and course activity.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 720 ? 3 : 2;

                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _AdminMetric(
                        title: 'Students',
                        value: '${summary.studentCount}',
                        icon: Icons.school_outlined,
                        color: AppColors.emerald,
                      ),
                      _AdminMetric(
                        title: 'Teachers',
                        value: '${summary.teacherCount}',
                        icon: Icons.co_present_outlined,
                        color: AppColors.secondaryGreen,
                      ),
                      _AdminMetric(
                        title: 'Pending accounts',
                        value: '${summary.pendingUsers}',
                        icon: Icons.pending_actions_outlined,
                        color: const Color(0xFFB07C19),
                      ),
                      _AdminMetric(
                        title: 'Courses',
                        value: '${summary.courseCount}',
                        icon: Icons.menu_book_outlined,
                        color: AppColors.emerald,
                      ),
                      _AdminMetric(
                        title: 'Published courses',
                        value: '${summary.publishedCourseCount}',
                        icon: Icons.public_outlined,
                        color: AppColors.secondaryGreen,
                      ),
                      _AdminMetric(
                        title: 'Enrollments',
                        value: '${summary.enrollmentCount}',
                        icon: Icons.playlist_add_check_circle_outlined,
                        color: AppColors.emerald,
                      ),
                      _AdminMetric(
                        title: 'Pending enrollments',
                        value: '${summary.pendingFirestoreEnrollments}',
                        icon: Icons.pending_actions_outlined,
                        color: AppColors.emerald,
                      ),
                      ],

                    );
                  },
                ),
                ..._buildProgressStatsWidgets(),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Needs your attention',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QueueSummary(
                        label: 'Accounts awaiting review',
                        count: summary.pendingUsers,
                      ),
                      _QueueSummary(
                        label: 'Pending enrollments',
                        count: summary.pendingFirestoreEnrollments,
                      ),
                    ],
                  ),
                ),
              ),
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

class _AdminMetric extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _AdminMetric({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.ivoryLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            title,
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
    );
  }
}

class _QueueSummary extends StatelessWidget {
  final String label;
  final int count;

  const _QueueSummary({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 8, color: AppColors.gold),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          Text(
            '$count',
            style: const TextStyle(
              color: AppColors.emerald,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    final isStudent = widget.role == 'student';
    final title = isStudent ? 'Students' : 'Teachers';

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
                  'Manage $title (${users.length})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: loadUsers,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (users.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 100),
              child: Column(
                children: [
                  Icon(
                    isStudent ? Icons.school_outlined : Icons.person_outline,
                    size: 60,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  Text('No $title found.'),
                ],
              ),
            ),
          ...users.map((user) {
            final name = (user['full_name'] ?? 'Unknown').toString();
            final email = (user['email'] ?? '').toString();
            final status = (user['status'] ?? 'pending').toString();
            final isActive = status == 'active';

            return Card(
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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../theme/app_theme.dart';
import 'admin_courses_screen.dart';
import 'admin_firestore_enrollments_screen.dart';

class AdminEnrollmentsScreen extends StatelessWidget {
  const AdminEnrollmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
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
              Tab(
                icon: Icon(Icons.fact_check_outlined),
                text: 'Firestore Requests',
              ),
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
            AdminFirestoreEnrollmentsScreen(),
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

  @override
  void initState() {
    super.initState();
    _summary = _loadSummary();
  }

  Future<_AdminSummary> _loadSummary() async {
    final db = FirebaseFirestore.instance;
    late final List<AggregateQuerySnapshot> counts;
    try {
      counts = await Future.wait([
        db
            .collection('users')
            .where('role', isEqualTo: 'student')
            .count()
            .get(),
        db
            .collection('users')
            .where('role', isEqualTo: 'teacher')
            .count()
            .get(),
        db
            .collection('users')
            .where('status', isEqualTo: 'pending')
            .count()
            .get(),
        db.collection('courses').count().get(),
        db
            .collection('courses')
            .where('published', isEqualTo: true)
            .count()
            .get(),
        db.collectionGroup('lessons').count().get(),
        db
            .collectionGroup('lessons')
            .where('reviewStatus', isEqualTo: 'pending')
            .count()
            .get(),
        db.collection('enrollments').count().get(),
        db
            .collection('enrollments')
            .where('status', isEqualTo: 'pending')
            .count()
            .get(),
      ]);
    } on FirebaseException catch (error, stackTrace) {
      debugPrint(
        'Admin overview Firestore query failed '
        '(code: ${error.code}): ${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Admin overview data load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }

    int? legacyEnrollmentRequests;
    int? legacyCourseProposals;
    String? legacyError;
    try {
      final enrollments = await Backend.instance.enrollments.watchAll().first;
      legacyEnrollmentRequests = enrollments
          .where((request) => request['status'] == 'pending')
          .length;
    } catch (error, stackTrace) {
      legacyError = error.toString();
      debugPrint('Admin overview enrollment request load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    try {
      final requests = await Backend.instance.courseRequests.watchAll().first;
      legacyCourseProposals = requests
          .where((request) => request['status'] == 'pending')
          .length;
    } catch (error, stackTrace) {
      legacyError = legacyError == null
          ? error.toString()
          : '$legacyError; $error';
      debugPrint('Admin overview course request load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    int value(int index) => counts[index].count ?? 0;
    return _AdminSummary(
      studentCount: value(0),
      teacherCount: value(1),
      pendingUsers: value(2),
      courseCount: value(3),
      publishedCourseCount: value(4),
      lessonCount: value(5),
      pendingLessons: value(6),
      enrollmentCount: value(7),
      pendingFirestoreEnrollments: value(8),
      legacyEnrollmentRequests: legacyEnrollmentRequests,
      legacyCourseProposals: legacyCourseProposals,
      legacyError: legacyError,
    );
  }

  Future<void> _refresh() async {
    final refreshed = _loadSummary();
    setState(() => _summary = refreshed);
    try {
      await refreshed;
    } catch (_) {
      // The FutureBuilder displays the logged failure and retry action.
    }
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
                        title: 'Firestore courses',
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
                        title: 'Firestore lessons',
                        value: '${summary.lessonCount}',
                        icon: Icons.library_books_outlined,
                        color: AppColors.emerald,
                      ),
                      _AdminMetric(
                        title: 'Lessons awaiting review',
                        value: '${summary.pendingLessons}',
                        icon: Icons.rate_review_outlined,
                        color: const Color(0xFFB07C19),
                      ),
                      _AdminMetric(
                        title: 'Firestore enrollments',
                        value: '${summary.enrollmentCount}',
                        icon: Icons.playlist_add_check_circle_outlined,
                        color: AppColors.emerald,
                      ),
                      _AdminMetric(
                        title: 'Pending Firestore requests',
                        value: '${summary.pendingFirestoreEnrollments}',
                        icon: Icons.playlist_add_check_circle_outlined,
                        color: AppColors.emerald,
                      ),
                      _AdminMetric(
                        title: 'Pending SQL enrollments',
                        value:
                            summary.legacyEnrollmentRequests?.toString() ?? '—',
                        icon: Icons.storage_outlined,
                        color: AppColors.secondaryGreen,
                      ),
                      _AdminMetric(
                        title: 'Pending SQL course proposals',
                        value: summary.legacyCourseProposals?.toString() ?? '—',
                        icon: Icons.library_add_check_outlined,
                        color: AppColors.secondaryGreen,
                      ),
                    ],
                  );
                },
              ),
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
                        label: 'Firestore enrollment requests',
                        count: summary.pendingFirestoreEnrollments,
                      ),
                      _QueueSummary(
                        label: 'Teacher lesson submissions',
                        count: summary.pendingLessons,
                      ),
                    ],
                  ),
                ),
              ),
              if (summary.legacyError != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'SQL-backed overview counts are unavailable. '
                      '${summary.legacyError}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                ),
              ],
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
      final result = await Backend.instance.users.listByRole(widget.role);

      if (!mounted) return;

      setState(() {
        users = result.map((data) {
          return {
            ...data,
            'uid': data['id']?.toString() ?? '',
            'full_name': data['name'] ?? data['full_name'] ?? 'Unknown',
          };
        }).toList();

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
    final uid = user['uid']?.toString();

    if (uid == null || uid.isEmpty) return;

    final action = status == 'active'
        ? 'Approve / Activate'
        : status == 'rejected'
        ? 'Reject'
        : 'Deactivate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$action Account?'),
        content: Text('Do you want to $action ${user['full_name']} account?'),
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
      await Backend.instance.users.setStatus(uid, status);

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

class AdminEnrollmentsTab extends StatelessWidget {
  const AdminEnrollmentsTab({super.key});

  Future<void> _review(
    BuildContext context,
    String id,
    String status,
  ) async {
    try {
      await Backend.instance.enrollments.review(id, status);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Enrollment $status.')));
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
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Backend.instance.enrollments.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text('Could not load enrollments: ${snapshot.error}',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {},
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final enrollments = snapshot.data!;
        if (enrollments.isEmpty) {
          return const Center(child: Text('No enrollments found.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: enrollments.length,
          itemBuilder: (context, index) {
            final enrollment = enrollments[index];
            final studentId = (enrollment['studentId'] ?? '').toString();
            final courseId = (enrollment['courseId'] ?? '').toString();
            final status = (enrollment['status'] ?? 'pending').toString();

            return FutureBuilder<List<Map<String, dynamic>?>>(
              future: Future.wait([
                Backend.instance.users.get(studentId),
                Backend.instance.courses.byId(courseId),
              ]),
              builder: (context, detailSnapshot) {
                final student = detailSnapshot.data?[0];
                final course = detailSnapshot.data?[1];
                final studentName =
                    (student?['name'] ??
                        enrollment['studentName'] ??
                        studentId)
                        .toString();
                final studentEmail = (student?['email'] ?? '').toString();
                final courseTitle =
                    (course?['title'] ?? courseId).toString();
                final enrolledAt = enrollment['enrolledAt'];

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
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    studentName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (studentEmail.isNotEmpty)
                                    Text(studentEmail),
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
                          courseTitle,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (enrolledAt != null)
                          Text('Enrolled: $enrolledAt'),
                        if (status == 'pending') ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () =>
                                      _review(context, enrollment['id'] as String, 'approved'),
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
                                  onPressed: () =>
                                      _review(context, enrollment['id'] as String, 'rejected'),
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
          },
        );
      },
    );
  }
}

// COURSE REQUEST APPROVAL MANAGEMENT

class AdminCourseRequestsTab extends StatelessWidget {
  const AdminCourseRequestsTab({super.key});

  Future<void> _review(
    BuildContext context,
    String id,
    String status,
  ) async {
    try {
      await Backend.instance.courseRequests.review(id, status);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Course request $status.')));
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
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Backend.instance.courseRequests.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 45, color: Colors.red),
                  const SizedBox(height: 12),
                  Text('Could not load course requests: ${snapshot.error}',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {},
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = snapshot.data!;
        if (requests.isEmpty) {
          return const Center(child: Text('No course requests found.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            final id = request['id'] as String;
            final title = (request['title'] ?? 'Untitled Course').toString();
            final description =
                (request['description'] ?? '').toString();
            final level = (request['level'] ?? '').toString();
            final teacher =
                (request['teacherName'] ?? 'Unknown Teacher').toString();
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
                              onPressed: () =>
                                  _review(context, id, 'approved'),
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
                              onPressed: () => _review(context, id, 'rejected'),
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
      },
    );
  }
}

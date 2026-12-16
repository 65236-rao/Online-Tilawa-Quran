import 'package:flutter/material.dart';

import '../../services/api/api_admin_enrollment_service.dart';
import '../../services/api/api_admin_user_service.dart';
import '../../services/api/api_course_request_service.dart';

class AdminEnrollmentsScreen extends StatelessWidget {
  const AdminEnrollmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.school), text: 'Students'),
              Tab(icon: Icon(Icons.person_outline), text: 'Teachers'),
              Tab(icon: Icon(Icons.assignment), text: 'Enrollments'),
              Tab(icon: Icon(Icons.library_add_check), text: 'Course Requests'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AdminUsersTab(role: 'student'),
            AdminUsersTab(role: 'teacher'),
            AdminEnrollmentsTab(),
            AdminCourseRequestsTab(),
          ],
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
      final result = await ApiAdminUserService.instance.getAllUsers();

      if (!mounted) return;

      setState(() {
        users = result.where((user) => user['role'] == widget.role).toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  // CREATE TEACHER
  Future<void> createTeacher() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Create Teacher'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Create'),
            ),
          ],
        ),
      );

      if (result != true) return;

      if (name.text.trim().isEmpty ||
          email.text.trim().isEmpty ||
          !email.text.contains('@') ||
          password.text.length < 6) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Enter a valid name, email and password (6+ characters).',
            ),
          ),
        );
        return;
      }

      final message = await ApiAdminUserService.instance.createTeacher(
        fullName: name.text.trim(),
        email: email.text.trim(),
        password: password.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

      await loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      name.dispose();
      email.dispose();
      password.dispose();
    }
  }

  // CHANGE USER STATUS
  Future<void> changeStatus(Map<String, dynamic> user, String status) async {
    final id = int.tryParse(user['id'].toString());
    if (id == null) return;

    final action = status == 'active' ? 'Activate' : 'Deactivate';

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
      final message = await ApiAdminUserService.instance.updateUserStatus(
        userId: id,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

      await loadUsers();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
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
              if (!isStudent)
                FilledButton.icon(
                  onPressed: createTeacher,
                  icon: const Icon(Icons.add),
                  label: const Text('Create Teacher'),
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
                    Row(
                      children: [
                        const Text('Status: '),
                        Chip(
                          label: Text(status.toUpperCase()),
                          backgroundColor: isActive
                              ? Colors.green.shade100
                              : Colors.orange.shade100,
                        ),
                        const Spacer(),
                        if (status != 'pending')
                          TextButton(
                            onPressed: () => changeStatus(
                              user,
                              isActive ? 'inactive' : 'active',
                            ),
                            child: Text(
                              isActive ? 'Deactivate' : 'Activate',
                              style: TextStyle(
                                color: isActive ? Colors.red : Colors.green,
                              ),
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
    _loadEnrollments();
  }

  Future<void> _loadEnrollments() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await ApiAdminEnrollmentService.instance
          .getAllEnrollments();

      if (!mounted) return;

      setState(() {
        enrollments = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  Future<void> _updateStatus(
    Map<String, dynamic> enrollment,
    String status,
  ) async {
    final id = int.tryParse(enrollment['id'].toString());
    if (id == null) return;

    final action = status == 'approved' ? 'Approve' : 'Reject';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$action Enrollment?'),
        content: Text('Do you want to $action this enrollment request?'),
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
      final message = await ApiAdminEnrollmentService.instance.updateStatus(
        enrollmentId: id,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

      await _loadEnrollments();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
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
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadEnrollments,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (enrollments.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadEnrollments,
        child: ListView(
          children: const [
            SizedBox(height: 150),
            Icon(Icons.inbox_outlined, size: 60, color: Colors.grey),
            SizedBox(height: 12),
            Center(child: Text('No enrollment requests found.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadEnrollments,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: enrollments.length,
        itemBuilder: (context, index) {
          final enrollment = enrollments[index];
          final status = (enrollment['status'] ?? 'pending').toString();
          final studentName = (enrollment['student_name'] ?? 'Unknown Student')
              .toString();
          final email = (enrollment['student_email'] ?? '').toString();
          final course = (enrollment['course_title'] ?? 'Unknown Course')
              .toString();
          final level = (enrollment['course_level'] ?? '').toString();
          final date = (enrollment['enrolled_at'] ?? '').toString();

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
                              studentName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(email),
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
                    course,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (level.isNotEmpty) Text('Level: $level'),
                  const SizedBox(height: 8),
                  Text('Enrollment date: $date'),
                  if (status.toLowerCase() == 'pending') ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                _updateStatus(enrollment, 'approved'),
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
                                _updateStatus(enrollment, 'rejected'),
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
      ),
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
  final Set<int> processingIds = {};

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
      final result = await ApiCourseRequestService.instance.getAllRequests();

      if (!mounted) return;

      setState(() {
        requests = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  Future<void> updateRequest(
    Map<String, dynamic> request,
    String status,
  ) async {
    final id = int.tryParse(request['id'].toString());
    if (id == null || processingIds.contains(id)) return;

    final action = status == 'approved' ? 'Approve' : 'Reject';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$action Course Request?'),
        content: Text('Do you want to $action "${request['title']}"?'),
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

    if (confirmed != true || !mounted) return;

    setState(() {
      processingIds.add(id);
    });

    try {
      final message = await ApiCourseRequestService.instance.updateStatus(
        requestId: id,
        status: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

      await loadRequests();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          processingIds.remove(id);
        });
      }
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
              Text(errorMessage!, textAlign: TextAlign.center),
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

    return RefreshIndicator(
      onRefresh: loadRequests,
      child: requests.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 140),
                Icon(Icons.inbox_outlined, size: 60, color: Colors.grey),
                SizedBox(height: 12),
                Center(child: Text('No course requests found.')),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final request = requests[index];
                final id = int.tryParse(request['id'].toString()) ?? 0;
                final title = (request['title'] ?? 'Untitled Course')
                    .toString();
                final description = (request['description'] ?? '').toString();
                final level = (request['level'] ?? '').toString();
                final teacher = (request['teacher_name'] ?? 'Unknown Teacher')
                    .toString();
                final email = (request['teacher_email'] ?? '').toString();
                final status = (request['status'] ?? 'pending').toString();
                final isPending = status == 'pending';
                final isProcessing = processingIds.contains(id);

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
                        if (email.isNotEmpty) Text(email),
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
                                  onPressed: isProcessing
                                      ? null
                                      : () =>
                                            updateRequest(request, 'approved'),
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
                                  onPressed: isProcessing
                                      ? null
                                      : () =>
                                            updateRequest(request, 'rejected'),
                                  icon: const Icon(Icons.close),
                                  label: const Text('Reject'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isProcessing)
                            const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: LinearProgressIndicator(),
                            ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

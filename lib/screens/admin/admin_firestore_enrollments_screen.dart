import 'package:flutter/material.dart';

import '../../services/api/api_admin_enrollment_service.dart';
import '../../theme/app_theme.dart';

class AdminFirestoreEnrollmentsScreen extends StatefulWidget {
  const AdminFirestoreEnrollmentsScreen({super.key});

  @override
  State<AdminFirestoreEnrollmentsScreen> createState() =>
      _AdminFirestoreEnrollmentsScreenState();
}

class _AdminFirestoreEnrollmentsScreenState
    extends State<AdminFirestoreEnrollmentsScreen> {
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
        enrollments = all.where((e) => (e['status'] ?? '').toString() == 'pending').toList();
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

  Future<void> _review(String id, String status) async {
    try {
      final enrollmentId = int.tryParse(id) ?? 0;
      await ApiAdminEnrollmentService.instance.updateStatus(
        enrollmentId: enrollmentId,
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
              Text('Could not load enrollment requests: $errorMessage',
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
      return const Center(child: Text('No pending enrollment requests.'));
    }

    return RefreshIndicator(
      onRefresh: loadEnrollments,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: enrollments.length,
        itemBuilder: (context, index) {
          final enrollment = enrollments[index];
          final id = enrollment['id'].toString();
          final title = (enrollment['course_title'] ?? 'Untitled course').toString();
          final name =
              (enrollment['student_name'] ?? enrollment['student_id'] ?? 'Unknown')
                  .toString();
          final email = (enrollment['student_email'] ?? '').toString();

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text('$name • $email'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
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
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _review(id, 'approved'),
                          icon: const Icon(Icons.check),
                          label: const Text('Approve'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.emerald,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

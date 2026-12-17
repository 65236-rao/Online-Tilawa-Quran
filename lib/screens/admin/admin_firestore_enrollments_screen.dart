import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';

class AdminFirestoreEnrollmentsScreen extends StatelessWidget {
  const AdminFirestoreEnrollmentsScreen({super.key});

  Future<void> _review(
    BuildContext context,
    Map<String, dynamic> enrollment,
    String status,
  ) async {
    try {
      await Backend.instance.enrollments.review(
        enrollment['id'] as String,
        status,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update enrollment: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Backend.instance.enrollments.watchPending(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load enrollment requests: ${snapshot.error}',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final enrollments = snapshot.data!;
        if (enrollments.isEmpty) {
          return const Center(child: Text('No pending course requests.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: enrollments.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final enrollment = enrollments[index];
            final studentId = (enrollment['studentId'] ?? '').toString();
            final courseId = (enrollment['courseId'] ?? '').toString();
            return FutureBuilder<List<Map<String, dynamic>?>>(
              future: Future.wait<Map<String, dynamic>?>([
                Backend.instance.users.get(studentId),
                Backend.instance.courses.byId(courseId),
              ]),
              builder: (context, detailSnapshot) {
                final student = detailSnapshot.data?[0];
                final course = detailSnapshot.data?[1];
                final title = (course?['title'] ?? courseId).toString();
                final name =
                    (student?['name'] ?? student?['email'] ?? studentId)
                        .toString();
                return Card(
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
                        Text('$name • ${student?['email'] ?? studentId}'),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _review(context, enrollment, 'rejected'),
                                icon: const Icon(Icons.close),
                                label: const Text('Reject'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () =>
                                    _review(context, enrollment, 'approved'),
                                icon: const Icon(Icons.check),
                                label: const Text('Approve'),
                              ),
                            ),
                          ],
                        ),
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

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class PendingApprovalScreen extends StatelessWidget {
  final String email;
  final String role;
  final String? submittedDate;

  const PendingApprovalScreen({
    super.key,
    required this.email,
    required this.role,
    this.submittedDate,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = submittedDate ?? 'Oct 24, 2023';

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Application Status'),
        backgroundColor: AppColors.emerald,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                color: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: AppColors.goldSoft),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: AppColors.paleYellow,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.gold, width: 2),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.hourglass_top_rounded,
                            size: 36,
                            color: AppColors.emerald,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'PENDING ADMIN APPROVAL',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.emerald,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Your application for a $role account ($email) has been submitted successfully.\n\nOur administration team is currently reviewing your profile.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.ivoryLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: AppColors.muted,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Submitted Date: $dateStr',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Row(
                              children: [
                                Icon(
                                  Icons.mark_email_read,
                                  size: 16,
                                  color: AppColors.muted,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Sender: info.quransystem@gmail.com',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Support email: info.quransystem@gmail.com',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.support_agent),
                          label: const Text('Contact Support'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Return to Login'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

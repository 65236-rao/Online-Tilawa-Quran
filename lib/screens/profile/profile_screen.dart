import 'package:flutter/material.dart';

import '../../services/api/api_enrollment_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../services/api/api_quiz_service.dart';
import '../../widgets/progress_card.dart';
import '../../widgets/section_title.dart';

class ProfileScreen extends StatefulWidget {
  final String studentName;
  final String email;

  const ProfileScreen({
    super.key,
    this.studentName = 'Quran Student',
    this.email = 'Keep learning, one verse at a time',
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String get studentName => widget.studentName;
  String get email => widget.email;

  double _progress = 0;
  int _courseCount = 0;
  int _lessonsDone = 0;
  int _quizzesTaken = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final enr = await ApiEnrollmentService.instance.getMyEnrollments();
      final attempts = await ApiQuizService.instance.myAttemptsMap();
      var done = 0;
      var total = 0;
      try {
        final progress = await apiProgressService.getMyProgress();
        final courses = (progress['courses'] as List<dynamic>?) ?? const [];
        for (final c in courses) {
          final lessons = (c['lessons'] as List<dynamic>?) ?? const [];
          for (final l in lessons) {
            total++;
            if ((l['status'] ?? '').toString() == 'completed') done++;
          }
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _courseCount = enr.length;
        _lessonsDone = done;
        _progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0).toDouble();
        _quizzesTaken = attempts.length;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appCream,
      appBar: AppBar(
        backgroundColor: appCream,
        foregroundColor: appInk,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildProfileHeader(context),
                const SizedBox(height: 28),
                const SectionTitle(
                  title: 'Your learning journey',
                  subtitle: 'Every small step brings you closer.',
                ),
                const SizedBox(height: 14),
                ProgressCard(
                  title: 'Overall progress',
                  subtitle: 'Keep your daily Quran learning consistent.',
                  progress: _progress,
                  icon: Icons.auto_stories_rounded,
                ),
                const SizedBox(height: 24),
                const SectionTitle(title: 'Learning overview'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.menu_book_rounded,
                        value: '$_courseCount',
                        label: 'Courses',
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.check_circle_outline_rounded,
                        value: '$_lessonsDone',
                        label: 'Lessons done',
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.quiz_outlined,
                        value: '$_quizzesTaken',
                        label: 'Quizzes taken',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildReminderCard(),
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'May your journey with the Quran be full of barakah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: appMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: appEmerald,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: appGold, width: 2),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 44,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            studentName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            email,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile editing will be available soon.'),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.65)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appGold.withValues(alpha: 0.6)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.wb_twilight_rounded, color: appEmerald, size: 28),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A little learning every day',
                  style: TextStyle(
                    color: appInk,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Set aside a few quiet minutes today to read, listen, '
                  'and reflect.',
                  style: TextStyle(color: appMuted, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAE8DF)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: appEmerald, size: 25),
          const SizedBox(height: 10),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: appInk,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: appMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

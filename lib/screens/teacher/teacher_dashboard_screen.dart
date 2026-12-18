import 'package:flutter/material.dart';

import '../../theme/app_brand.dart';
import '../../theme/app_theme.dart';
import '../../theme/brand_mark.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../services/api/api_attendance_service.dart';
import '../../services/api/api_assignment_service.dart';
import '../../services/api/api_quiz_service.dart';
import 'teacher_course_manager_screen.dart';

class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  String _name = 'Teacher';
  int _students = 0;
  int _courses = 0;
  int _pending = 0;
  int _quizzes = 0;
  List<Map<String, String>> _classes = [];
  List<Map<String, String>> _activities = [];
  List<Map<String, dynamic>> _studentRows = [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final prefsToken = await ApiAuthService.instance.getCurrentToken();
      if (prefsToken == null || prefsToken.isEmpty) {
        throw StateError('Please sign in as a teacher first.');
      }

      final courses = await ApiTeacherCourseService.instance.getMine();
      if (!mounted) return;

      var totalStudents = 0;
      final classes = <Map<String, String>>[];
      final recent = <Map<String, dynamic>>[];
      final subjects = <String>{};
      var totalPending = 0;
      var totalQuizzes = 0;

      for (final c in courses) {
        final cid = c['id'];
        if (cid == null) continue;
        final title = (c['title'] ?? '').toString();
        final level = (c['level'] ?? '').toString();
        subjects.add(level.isEmpty ? 'Quran Reading' : level);

        classes.add({
          'title': title,
          'time': level.isEmpty ? 'Self-paced' : level,
          'students': '${c['student_count'] ?? 0} students',
          'icon': 'book',
        });

        try {
          final attendance =
              await ApiAttendanceService.instance.getForCourse(cid);
          final seen = <int>{};
          for (final a in attendance) {
            final sid = a['student_id'];
            if (sid == null || seen.contains(sid)) continue;
            seen.add(sid);
            totalStudents++;
            recent.add({
              'studentName': (a['student_name'] ?? 'A student').toString(),
              'courseTitle': title,
              'enrolledAt': a['attendance_date'] ?? '',
            });
          }
        } catch (_) {}

        try {
          final assignments =
              await ApiAssignmentService.instance.getForCourse(cid);
          totalPending += assignments
              .where((a) => (a['status'] ?? '').toString() == 'Pending')
              .length;
        } catch (_) {}

        try {
          final quizzes =
              await ApiQuizService.instance.getForCourse(cid);
          totalQuizzes += quizzes.length;
        } catch (_) {}
      }

      recent.sort((a, b) {
        final x = a['enrolledAt'], y = b['enrolledAt'];
        return y.toString().compareTo(x.toString());
      });

      final activities = <Map<String, String>>[];
      for (final e in recent.take(5)) {
        final name = (e['studentName'] ?? 'A student').toString();
        activities.add({
          'title': 'New enrollment',
          'subtitle': '$name joined ${e['courseTitle']}',
          'time': _timeAgoStr(e['enrolledAt'].toString()),
          'icon': 'event',
        });
      }

      setState(() {
        _courses = courses.length;
        _students = totalStudents;
        _pending = totalPending;
        _quizzes = totalQuizzes;
        _classes = classes;
        _activities = activities;
        _studentRows = _studentRows;
        _loading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Teacher dashboard API load failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  static String _timeAgoStr(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final d = DateTime.tryParse(dateStr);
      if (d == null) return '';
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
      if (diff.inHours < 24) return '${diff.inHours} h ago';
      if (diff.inDays < 7) return '${diff.inDays} d ago';
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    } catch (_) {
      return '';
    }
  }

  Widget _buildStudentProgress() {
    if (_studentRows.isEmpty) return _emptyNote('No enrolled students yet.');
    final rows = _studentRows.take(6).toList();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${rows[i]['name']}',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        '${(((rows[i]['progress'] as num?) ?? 0) * 100).round()}%',
                        style: const TextStyle(
                          color: AppColors.emerald,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${rows[i]['course']}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ((rows[i]['progress'] as num?) ?? 0)
                          .toDouble()
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      minHeight: 8,
                      color: AppColors.emerald,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyNote(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.muted, fontSize: 13),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 42),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load the teacher dashboard.\n$_loadError',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 24),
                  _buildWelcomeCard(),
                  const SizedBox(height: 24),
                  const _SectionHeading(
                    title: 'Your Overview',
                    subtitle: 'A quick look at your teaching activity',
                  ),
                  const SizedBox(height: 14),
                  _buildStatistics(),
                  const SizedBox(height: 28),
                  const _SectionHeading(
                    title: 'Your Courses',
                    subtitle: 'The courses you are teaching',
                  ),
                  const SizedBox(height: 14),
                  if (_classes.isEmpty)
                    _emptyNote(
                      'No courses have been assigned to your account yet.',
                    ),
                  ..._classes.map(_buildClassCard),
                  const SizedBox(height: 28),
                  const _SectionHeading(
                    title: 'Student Progress',
                    subtitle: 'How your students are doing',
                  ),
                  const SizedBox(height: 14),
                  _buildStudentProgress(),
                  const SizedBox(height: 28),
                  const _SectionHeading(
                    title: 'Recent Activity',
                    subtitle: 'The latest updates from your students',
                  ),
                  const SizedBox(height: 14),
                  _activities.isEmpty
                      ? _emptyNote('No activity yet.')
                      : _buildRecentActivity(),
                  const SizedBox(height: 24),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const TilawaBrandMark(size: 48),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppBrand.academyUpper,
                style: TextStyle(
                  color: AppColors.emerald,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Teacher Portal',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('You are all caught up!')),
            );
          },
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.emerald,
            size: 28,
          ),
        ),
        CircleAvatar(
          backgroundColor: AppColors.emerald.withValues(alpha: 0.12),
          child: const Icon(Icons.person_outline_rounded, color: AppColors.emerald),
        ),
      ],
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.emerald,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -12,
            child: Icon(
              Icons.auto_awesome,
              size: 105,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'TEACHER DASHBOARD',
                  style: TextStyle(
                    color: AppColors.goldSoft,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Assalamu Alaikum,',
                style: TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 5),
              Text(
                _name.isEmpty ? 'Teacher 👋' : '$_name 👋',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Every lesson is an opportunity to inspire a love for the Quran.',
                style: TextStyle(
                  color: AppColors.emerald.withValues(alpha: 0.1),
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.gold,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _todayDate(),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns = constraints.maxWidth >= 600 ? 4 : 2;
        final double itemWidth =
            (constraints.maxWidth - (columns - 1) * 12) / columns;

        final items = [
          _StatData(
            title: 'Students',
            value: '$_students',
            detail: 'Enrolled learners',
            icon: Icons.groups_2_outlined,
            color: AppColors.emerald,
          ),
          _StatData(
            title: 'Active Courses',
            value: '$_courses',
            detail: 'Currently teaching',
            icon: Icons.menu_book_rounded,
            color: AppColors.gold,
          ),
          _StatData(
            title: 'Assignments',
            value: '$_pending',
            detail: 'Awaiting review',
            icon: Icons.assignment_outlined,
            color: AppColors.secondaryGreen,
          ),
          _StatData(
            title: 'Quizzes',
            value: '$_quizzes',
            detail: 'Created by you',
            icon: Icons.quiz_outlined,
            color: AppColors.goldSoft,
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((item) {
            return SizedBox(
              width: itemWidth,
              child: _StatisticsCard(data: item),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildClassCard(Map<String, String> item) {
    final icon = switch (item['icon']) {
      'school' => Icons.school_outlined,
      'menu_book' => Icons.menu_book_rounded,
      _ => Icons.book_outlined,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.paleYellow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.emerald, size: 25),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title']!,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item['time']!,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  item['students']!,
                  style: const TextStyle(
                    color: AppColors.emerald,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TeacherCourseManagerScreen(),
              ),
            ),
            child: const Text('Manage'),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: _activities.asMap().entries.map((entry) {
          final item = entry.value;
          final isLast = entry.key == _activities.length - 1;

          final icon = switch (item['icon']) {
            'trending_up' => Icons.trending_up_rounded,
            'event' => Icons.event_outlined,
            _ => Icons.assignment_outlined,
          };

          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.paleYellow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.emerald, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title']!,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item['subtitle']!,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item['time']!,
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFooter() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Made with care for Quran education',
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ),
    );
  }

  String _todayDate() {
    final now = DateTime.now();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeading({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.emerald,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _StatData {
  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  const _StatData({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });
}

class _StatisticsCard extends StatelessWidget {
  final _StatData data;

  const _StatisticsCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, color: data.color, size: 22),
          ),
          const SizedBox(height: 16),
          Text(
            data.value,
            style: const TextStyle(
              color: AppColors.emerald,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            data.detail,
            style: const TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

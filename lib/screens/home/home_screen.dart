import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';
import '../../widgets/notifications_sheet.dart';
import '../../widgets/tilawa_ui.dart';
import 'student_dashboard.dart';
import '../quran/bookmarks_screen.dart';
import '../quran/surah_reader_screen.dart';
import '../student/student_assignments_screen.dart';
import '../student/student_enrollments_screen.dart';
import '../student/student_my_courses_screen.dart';
import '../student/student_progress_screen.dart';
import '../student/student_quizzes_screen.dart';
import '../student/student_results_screen.dart';

/// Bumped whenever a page pushed from Home is closed, so the learning
/// stats card reloads with fresh progress.
final ValueNotifier<int> _learningRefresh = ValueNotifier<int>(0);

/// Screen 4: Home dashboard.
class HomeScreen extends StatelessWidget {
  /// Switches the bottom navigation to the Quran / Courses tab.
  final VoidCallback? onOpenQuranTab;
  final VoidCallback? onOpenCoursesTab;
  final VoidCallback? onOpenResultsTab;

  const HomeScreen({
    super.key,
    this.onOpenQuranTab,
    this.onOpenCoursesTab,
    this.onOpenResultsTab,
  });

  void _push(BuildContext context, Widget page) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => page))
      .then((_) => _learningRefresh.value++);

  Future<void> _openSurah(
    BuildContext context,
    int surahNo,
    int verseNo,
  ) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final surahs = await QuranRepository.instance.load();
      if (surahNo < 1 || surahNo > surahs.length) return;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => SurahReaderScreen(
            surah: surahs[surahNo - 1],
            initialVerse: verseNo,
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not load the Quran data.')),
      );
    }
  }

  void _notifications(BuildContext context) {
    showNotificationsSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = UserStateService.instance;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    _header(context),
                    const SizedBox(height: 18),
                    StudentDashboard(
                      refresh: _learningRefresh,
                      onOpenCourses: () =>
                          _push(context, const StudentMyCoursesScreen()),
                      onOpenResults: onOpenResultsTab ??
                          () => _push(context, const StudentResultsScreen()),
                      onOpenAssignments: () =>
                          _push(context, const StudentAssignmentsScreen()),
                      onOpenCourse: (_) =>
                          _push(context, const StudentMyCoursesScreen()),
                    ),
                    const SizedBox(height: 20),
                    const TSectionTitle('Your Quran'),
                    _ContinueReadingCard(
                      onResume: (s, v) => _openSurah(context, s, v),
                    ),
                    const SizedBox(height: 12),
                    _DailyAyahCard(onOpen: (s, v) => _openSurah(context, s, v)),
                    const SizedBox(height: 20),
                    const TSectionTitle('More'),
                    _HomeTile(
                      icon: Icons.assignment_outlined,
                      title: 'My assignments',
                      subtitle: 'See homework, submit work and view grades',
                      onTap: () =>
                          _push(context, const StudentAssignmentsScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.quiz_outlined,
                      title: 'Quizzes',
                      subtitle: 'Test yourself on your courses',
                      onTap: () => _push(context, const StudentQuizzesScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.assignment_turned_in_outlined,
                      title: 'My Enrollments',
                      subtitle: 'View enrollment requests and status',
                      onTap: () =>
                          _push(context, const StudentEnrollmentsScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.insights_rounded,
                      title: 'My Progress',
                      subtitle: 'Lesson progress and certificates',
                      onTap: () =>
                          _push(context, const StudentProgressScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.bookmark_rounded,
                      title: 'Bookmarks',
                      subtitle: 'Verses you saved to return to',
                      onTap: () => _push(context, const BookmarksScreen()),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snap) {
        var name = (snap.data?.getString('api_user_name') ?? '').trim();
        if (name.isEmpty) {
          final email = UserStateService.instance.rememberedEmail;
          name = email.isNotEmpty ? email.split('@')[0] : 'Welcome';
        }
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Assalamu Alaikum,',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Material(
              color: AppColors.paleGreen,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _notifications(context),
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
        );
      },
    );
  }

}

class _DailyAyahCard extends StatelessWidget {
  final void Function(int surah, int verse) onOpen;

  const _DailyAyahCard({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Surah>>(
      future: QuranRepository.instance.load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.data == null ||
            snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final surahs = snapshot.data!;
        final totalVerses = surahs.fold<int>(
          0,
          (total, surah) => total + surah.verses.length,
        );
        if (totalVerses == 0) return const SizedBox.shrink();

        final dayNumber = DateUtils.dateOnly(DateTime.now())
            .difference(DateTime(2024))
            .inDays;
        var verseIndex = dayNumber % totalVerses;
        var surahIndex = 0;
        while (verseIndex >= surahs[surahIndex].verses.length) {
          verseIndex -= surahs[surahIndex].verses.length;
          surahIndex++;
        }

        final surah = surahs[surahIndex];
        final verse = surah.verses[verseIndex];
        return Material(
          color: AppColors.ivoryLight,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: () => onOpen(surah.number, verse.number),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.paleYellow,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_outlined,
                          size: 19,
                          color: AppColors.emerald,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'AYAH FOR TODAY',
                          style: TextStyle(
                            color: AppColors.emerald,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      Text(
                        '${surah.number}:${verse.number}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    verse.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: 'AmiriQuran',
                      color: AppColors.ink,
                      fontSize: 28,
                      height: 1.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    verse.english,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 14,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${surah.transliteration} • ${surah.englishMeaning}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.emerald,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The dark-green/gold "Continue Reading" card. Fully data-driven: it reads
/// the saved position from UserStateService and the surah from
/// QuranRepository, and never shows a hardcoded verse.
class _ContinueReadingCard extends StatelessWidget {
  final void Function(int surah, int verse) onResume;
  const _ContinueReadingCard({required this.onResume});

  @override
  Widget build(BuildContext context) {
    final state = UserStateService.instance;
    return FutureBuilder<List<Surah>>(
      future: QuranRepository.instance.load(),
      builder: (context, snap) {
        final surahs = snap.data;
        final lastSurah = state.lastSurah;
        final hasSaved =
            state.hasLastRead &&
            surahs != null &&
            lastSurah != null &&
            lastSurah >= 1 &&
            lastSurah <= surahs.length;

        final Surah? surah = hasSaved
            ? surahs[lastSurah - 1]
            : (surahs != null && surahs.isNotEmpty ? surahs.first : null);
        final verse = hasSaved ? state.lastVerse! : 1;
        final total = surah?.totalVerses ?? 0;
        final progress = total == 0
            ? 0.0
            : (verse / total).clamp(0.0, 1.0).toDouble();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.emerald,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.emerald.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -10,
                bottom: -10,
                child: SizedBox(
                  width: 150,
                  height: 80,
                  child: CustomPaint(
                    painter: MosquePainter(
                      color: AppColors.gold.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasSaved ? 'CONTINUE READING' : 'START READING',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (surah == null)
                    const SizedBox(
                      height: 64,
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.gold),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                surah.arabicName,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  fontFamily: 'AmiriQuran',
                                  color: Colors.white,
                                  fontSize: 30,
                                ),
                              ),
                              Text(
                                surah.transliteration,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hasSaved
                                    ? 'Surah ${surah.number} • Ayah $verse of $total'
                                    : 'Surah ${surah.number} • $total ayahs',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 70,
                          height: 70,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 70,
                                height: 70,
                                child: CircularProgressIndicator(
                                  value: hasSaved ? progress : 0,
                                  strokeWidth: 7,
                                  color: AppColors.gold,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.18,
                                  ),
                                ),
                              ),
                              Text(
                                '${hasSaved ? (progress * 100).round() : 0}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.emeraldDeep,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onPressed: surah == null
                          ? null
                          : () => onResume(surah.number, verse),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            hasSaved ? 'Resume Reading' : 'Start Reading',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _HomeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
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
  }
}

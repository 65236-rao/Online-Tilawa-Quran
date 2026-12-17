import 'package:flutter/material.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';
import '../../theme/brand_mark.dart';
import '../about/quran_sources_screen.dart';
import '../quran/bookmarks_screen.dart';
import '../quran/surah_reader_screen.dart';
import '../student/student_assignments_screen.dart';
import '../student/student_enrollments_screen.dart';
import '../student/student_my_courses_screen.dart';
import '../student/student_quizzes_screen.dart';

/// Screen 4: Home dashboard.
class HomeScreen extends StatelessWidget {
  /// Switches the bottom navigation to the Quran / Courses tab.
  final VoidCallback? onOpenQuranTab;
  final VoidCallback? onOpenCoursesTab;

  const HomeScreen({super.key, this.onOpenQuranTab, this.onOpenCoursesTab});

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.ivory,
      builder: (_) => const Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none, size: 40, color: AppColors.emerald),
            SizedBox(height: 10),
            Text(
              'You are all caught up',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            SizedBox(height: 4),
            Text(
              'New assignments and class updates will appear here.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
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
                    _ContinueReadingCard(
                      onResume: (s, v) => _openSurah(context, s, v),
                    ),
                    const SizedBox(height: 14),
                    _DailyAyahCard(onOpen: (s, v) => _openSurah(context, s, v)),
                    const SizedBox(height: 24),
                    const Text(
                      'Quick Access',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _QuickTile(
                          icon: Icons.menu_book_rounded,
                          label: 'Quran',
                          onTap: onOpenQuranTab,
                        ),
                        _QuickTile(
                          icon: Icons.bookmark_rounded,
                          label: 'Bookmarks',
                          onTap: () => _push(context, const BookmarksScreen()),
                        ),
                        _QuickTile(
                          icon: Icons.insights_rounded,
                          label: 'Progress',
                          onTap: () =>
                              _push(context, const StudentMyCoursesScreen()),
                        ),
                        _QuickTile(
                          icon: Icons.school_rounded,
                          label: 'Courses',
                          onTap: onOpenCoursesTab,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    _dailyGoal(state),
                    if (state.readToday > 0) ...[
                      const SizedBox(height: 12),
                      _TodayActivityCard(
                        ayahsRead: state.readToday,
                        lastSurah: state.lastSurah,
                      ),
                    ],
                    const SizedBox(height: 24),
                    const Text(
                      'Learning',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _HomeTile(
                      icon: Icons.assignment_outlined,
                      title: 'My assignments',
                      subtitle: 'See homework, submit work and view grades',
                      onTap: () =>
                          _push(context, const StudentAssignmentsScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.assignment_turned_in_outlined,
                      title: 'My Enrollments',
                      subtitle: 'View enrollment requests and status',
                      onTap: () =>
                          _push(context, const StudentEnrollmentsScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.quiz_outlined,
                      title: 'Quizzes',
                      subtitle: 'Test yourself on your courses',
                      onTap: () => _push(context, const StudentQuizzesScreen()),
                    ),
                    _HomeTile(
                      icon: Icons.info_outline,
                      title: 'Sources and licenses',
                      subtitle: 'Where Quran text and translations come from',
                      onTap: () => _push(context, const QuranSourcesScreen()),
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
    final email = UserStateService.instance.rememberedEmail;
    final name = email.isNotEmpty ? email.split('@')[0] : '';
    return Row(
      children: [
        const TilawaBrandMark(size: 42),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Assalamu Alaikum',
                style: TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                name.isEmpty ? 'Welcome' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => _notifications(context),
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.emerald,
            size: 28,
          ),
        ),
      ],
    );
  }

  Widget _dailyGoal(UserStateService state) {
    const goal = UserStateService.dailyGoal;
    final done = state.readToday;
    final value = (done / goal).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.ivoryLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daily Goal',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Read $goal Ayahs today',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 9,
                          color: AppColors.emerald,
                          backgroundColor: AppColors.border,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${done > goal ? goal : done} / $goal',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Icon(
            Icons.emoji_events_rounded,
            size: 52,
            color: value >= 1 ? AppColors.gold : AppColors.goldSoft,
          ),
        ],
      ),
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

class _TodayActivityCard extends StatelessWidget {
  final int ayahsRead;
  final int? lastSurah;

  const _TodayActivityCard({required this.ayahsRead, required this.lastSurah});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.paleYellow.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_stories_outlined, color: AppColors.emerald),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$ayahsRead ayahs read today${lastSurah == null ? '' : ' • Last opened Surah $lastSurah'}',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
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

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _QuickTile({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.ivoryLight,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.emerald,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.gold, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppColors.emerald),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

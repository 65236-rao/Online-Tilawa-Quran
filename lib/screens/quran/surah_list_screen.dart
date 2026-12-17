import 'package:flutter/material.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';
import '../about/quran_sources_screen.dart';
import 'bookmarks_screen.dart';
import 'surah_reader_screen.dart';
import 'verse_search_screen.dart';

/// "Quran" tab: all 114 surahs with a quick filter.
class SurahListScreen extends StatefulWidget {
  final bool showSignIn;
  final VoidCallback? onSignIn;

  const SurahListScreen({super.key, this.showSignIn = false, this.onSignIn});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  late Future<List<Surah>> _future;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _future = QuranRepository.instance.load();
  }

  void _retry() {
    setState(() {
      _future = QuranRepository.instance.load();
    });
  }

  bool _matches(Surah s) {
    final q = _filter.trim().toLowerCase();
    if (q.isEmpty) return true;
    return s.number.toString() == q ||
        s.transliteration.toLowerCase().contains(q) ||
        s.englishMeaning.toLowerCase().contains(q) ||
        s.arabicName.contains(_filter.trim()) ||
        s.urduMeaning.contains(_filter.trim());
  }

  void _open(Surah s) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SurahReaderScreen(surah: s)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('The Holy Quran'),
        elevation: 0,
        actions: [
          if (widget.showSignIn)
            IconButton(
              tooltip: 'Sign in to your Tilawa account',
              icon: const Icon(Icons.person_outline_rounded),
              onPressed: widget.onSignIn,
            ),
          IconButton(
            tooltip: 'Search verses',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const VerseSearchScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Bookmarks',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BookmarksScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Sources and licenses',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const QuranSourcesScreen(),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Surah>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    const Text('Could not load the Quran data.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final surahs = snapshot.data!.where(_matches).toList();
          return Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.emeraldDeep, AppColors.secondaryGreen],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '114 SURAHS',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Read • Reflect • Remember',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.auto_stories_rounded,
                      color: AppColors.gold,
                      size: 38,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search Surah...',
                    prefixIcon: Icon(Icons.search, color: AppColors.muted),
                  ),
                  onChanged: (v) => setState(() => _filter = v),
                ),
              ),
              Expanded(
                child: surahs.isEmpty
                    ? const Center(child: Text('No surah matches your filter.'))
                    : ListenableBuilder(
                        listenable: UserStateService.instance,
                        builder: (context, _) {
                          final lastRead = UserStateService.instance.lastSurah;
                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: surahs.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              final s = surahs[i];
                              final current = s.number == lastRead;
                              return Material(
                                color: AppColors.ivoryLight,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: current
                                        ? AppColors.gold
                                        : AppColors.border,
                                    width: current ? 1.6 : 1,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => _open(s),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        StarBadge(
                                          label: '${s.number}',
                                          size: 44,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                s.transliteration,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                              Text(
                                                '${s.englishMeaning} • '
                                                '${s.revelationLabel} • '
                                                '${s.totalVerses} verses',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AppColors.muted,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                              if (current)
                                                const Padding(
                                                  padding: EdgeInsets.only(
                                                    top: 3,
                                                  ),
                                                  child: Text(
                                                    'Last read',
                                                    style: TextStyle(
                                                      color: AppColors.gold,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          s.arabicName,
                                          style: const TextStyle(
                                            fontFamily: 'AmiriQuran',
                                            fontSize: 24,
                                            color: AppColors.emerald,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right,
                                          color: AppColors.muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

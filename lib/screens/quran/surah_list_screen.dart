import 'package:flutter/material.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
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

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _chip(String label, {bool selected = false, VoidCallback? onTap}) =>
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Material(
          color: selected ? AppColors.emerald : Colors.white,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? AppColors.emerald : AppColors.border,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _lastReadCard(List<Surah> all) {
    final st = UserStateService.instance;
    if (!st.hasLastRead) return const SizedBox.shrink();
    final s = all.where((x) => x.number == st.lastSurah).firstOrNull;
    if (s == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Container(
        height: 146,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.emerald,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -60,
              top: -30,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold, width: 1.2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        size: 14,
                        color: AppColors.gold,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'LAST READ',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.transliteration,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Verse ${st.lastVerse} of ${s.totalVerses}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  const Spacer(),
                  Material(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _open(s),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Continue reading',
                              style: TextStyle(
                                color: AppColors.emeraldDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward,
                              size: 14,
                              color: AppColors.emeraldDark,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _surahTile(Surah s, bool current) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: current ? AppColors.gold : AppColors.border,
        width: current ? 1.4 : 1,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _open(s),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.ivory,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.gold, width: 1.2),
              ),
              child: Text(
                '${s.number}',
                style: const TextStyle(
                  color: AppColors.emerald,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.transliteration,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current
                        ? 'Last read • ${s.revelationLabel} • ${s.totalVerses} verses'
                        : '${s.englishMeaning} • ${s.revelationLabel} • '
                              '${s.totalVerses} verses',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: current ? AppColors.gold : AppColors.muted,
                      fontSize: 11.5,
                      fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              s.arabicName,
              style: const TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 20,
                color: AppColors.emerald,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<Surah>>(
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

            final all = snapshot.data!;
            final surahs = all.where(_matches).toList();
            return ListenableBuilder(
              listenable: UserStateService.instance,
              builder: (context, _) {
                final lastRead = UserStateService.instance.lastSurah;
                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 12, 14),
                        child: Row(
                          children: [
                            if (Navigator.of(context).canPop())
                              IconButton(
                                tooltip: 'Back',
                                icon: const Icon(Icons.arrow_back,
                                    color: AppColors.emerald),
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                              ),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Assalamu Alaikum 👋',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Read the Quran',
                                    style: TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Sources and licenses',
                              icon: const Icon(
                                Icons.info_outline,
                                color: AppColors.muted,
                              ),
                              onPressed: () =>
                                  _push(const QuranSourcesScreen()),
                            ),
                            if (widget.showSignIn)
                              Tooltip(
                                message: 'Sign in to your Tilawa account',
                                child: Material(
                                  color: AppColors.paleGreen,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: widget.onSignIn,
                                    child: const SizedBox(
                                      width: 42,
                                      height: 42,
                                      child: Icon(
                                        Icons.person,
                                        size: 20,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search surah by name or number',
                            prefixIcon: Icon(
                              Icons.search,
                              color: AppColors.muted,
                            ),
                          ),
                          onChanged: (v) => setState(() => _filter = v),
                        ),
                      ),
                    ),
                    if (_filter.isEmpty)
                      SliverToBoxAdapter(child: _lastReadCard(all)),
                    SliverToBoxAdapter(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: Row(
                          children: [
                            _chip('Surah', selected: true),
                            _chip(
                              'Bookmarks',
                              onTap: () => _push(const BookmarksScreen()),
                            ),
                            _chip(
                              'Verse search',
                              onTap: () => _push(const VerseSearchScreen()),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (surahs.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Text('No surah matches your filter.'),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        sliver: SliverList.separated(
                          itemCount: surahs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) => _surahTile(
                            surahs[i],
                            surahs[i].number == lastRead,
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

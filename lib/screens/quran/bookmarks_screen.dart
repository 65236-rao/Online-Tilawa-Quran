import 'package:flutter/material.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import 'surah_reader_screen.dart';

/// Screen 7: saved ayahs with search. Bookmarks live only on this device
/// (the save date is not stored, so none is shown).
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = UserStateService.instance;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 0,
        title: const Text(
          'Bookmarks',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<List<Surah>>(
        future: QuranRepository.instance.load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final surahs = snapshot.data;
          if (snapshot.hasError || surahs == null) {
            return const Center(child: Text('Could not load the Quran data.'));
          }

          return ListenableBuilder(
            listenable: state,
            builder: (context, _) {
              final q = _query.trim().toLowerCase();
              final all = state.bookmarks.where((b) {
                return b.surah >= 1 &&
                    b.surah <= surahs.length &&
                    b.verse >= 1 &&
                    b.verse <= surahs[b.surah - 1].verses.length;
              }).toList();
              final items = all.where((b) {
                if (q.isEmpty) return true;
                final s = surahs[b.surah - 1];
                return s.transliteration.toLowerCase().contains(q) ||
                    s.englishMeaning.toLowerCase().contains(q) ||
                    '${b.surah}:${b.verse}'.contains(q) ||
                    s.verses[b.verse - 1].english.toLowerCase().contains(q);
              }).toList();

              return Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Verses you saved to return to.',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ),
                  ),
                  if (all.length > 3)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Search bookmarks...',
                          prefixIcon: Icon(
                            Icons.search,
                            color: AppColors.muted,
                          ),
                        ),
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                all.isEmpty
                                    ? 'No bookmarks yet.\nTap the bookmark icon on any verse while reading.'
                                    : 'No bookmark matches your search.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) {
                              final b = items[i];
                              final surah = surahs[b.surah - 1];
                              final verse = surah.verses[b.verse - 1];
                              return Material(
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SurahReaderScreen(
                                        surah: surah,
                                        initialVerse: b.verse,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      6,
                                      4,
                                      16,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.bookmark,
                                              size: 16,
                                              color: AppColors.gold,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${surah.transliteration} '
                                                '${b.surah}:${b.verse}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              tooltip: 'More',
                                              icon: const Icon(
                                                Icons.more_vert,
                                                size: 18,
                                                color: AppColors.muted,
                                              ),
                                              onSelected: (_) =>
                                                  state.toggleBookmark(
                                                    b.surah,
                                                    b.verse,
                                                  ),
                                              itemBuilder: (_) => const [
                                                PopupMenuItem(
                                                  value: 'remove',
                                                  child: Text(
                                                    'Remove bookmark',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 12,
                                          ),
                                          child: Text(
                                            verse.arabic,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.right,
                                            textDirection: TextDirection.rtl,
                                            style: const TextStyle(
                                              fontFamily: 'AmiriQuran',
                                              fontSize: 22,
                                              height: 1.9,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 12,
                                          ),
                                          child: Text(
                                            verse.english,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.muted,
                                              fontSize: 13,
                                              height: 1.45,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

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
        title: const Text('Bookmarks'),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search bookmarks...',
                        prefixIcon: Icon(Icons.search, color: AppColors.muted),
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
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              final b = items[i];
                              final surah = surahs[b.surah - 1];
                              final verse = surah.verses[b.verse - 1];
                              return Material(
                                color: AppColors.ivoryLight,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SurahReaderScreen(
                                        surah: surah,
                                        initialVerse: b.verse,
                                      ),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: AppColors.emerald,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.bookmark,
                                            color: AppColors.gold,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                surah.transliteration,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                              Text(
                                                'Ayah ${b.verse} • ${b.surah}:${b.verse}',
                                                style: const TextStyle(
                                                  color: AppColors.emerald,
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                verse.english,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AppColors.muted,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Remove bookmark',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                          onPressed: () => state.toggleBookmark(
                                            b.surah,
                                            b.verse,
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

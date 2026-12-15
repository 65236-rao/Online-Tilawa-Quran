import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/quran_models.dart';

/// Loads the bundled Quran data once and keeps it in memory.
///
/// Data files (see assets/quran/): Arabic text with English (Saheeh
/// International) and Urdu (Abul A'la Maududi) translations. The app never
/// edits the text; it only displays it.
class QuranRepository {
  QuranRepository._();
  static final QuranRepository instance = QuranRepository._();

  List<Surah>? _surahs;
  Future<List<Surah>>? _loading;

  bool get isLoaded => _surahs != null;

  Future<List<Surah>> load() {
    final cached = _surahs;
    if (cached != null) return Future<List<Surah>>.value(cached);
    return _loading ??= _doLoad();
  }

  Future<List<Surah>> _doLoad() async {
    try {
      final en = await rootBundle.loadString('assets/quran/quran_en.json');
      final ur = await rootBundle.loadString('assets/quran/quran_ur.json');
      final result = await compute(parseQuranJson, <String>[en, ur]);
      _surahs = result;
      return result;
    } catch (e) {
      _loading = null; // allow a retry
      rethrow;
    }
  }

  /// The Bismillah, taken from verse 1 of Al-Fatihah in the bundled data
  /// (so no Quran text is ever typed by hand in the app code).
  String? get bismillah {
    final s = _surahs;
    if (s == null || s.isEmpty || s.first.verses.isEmpty) return null;
    return s.first.verses.first.arabic;
  }

  /// Simple translation search (English or Urdu). Needs at least 3 characters.
  List<SearchHit> search(String query, {int limit = 100}) {
    final surahs = _surahs;
    final q = query.trim();
    if (surahs == null || q.length < 3) return const <SearchHit>[];

    final lower = q.toLowerCase();
    final hits = <SearchHit>[];
    for (final s in surahs) {
      for (final v in s.verses) {
        if (v.english.toLowerCase().contains(lower)) {
          hits.add(
            SearchHit(surah: s, verse: v, language: 'English', text: v.english),
          );
        } else if (v.urdu.contains(q)) {
          hits.add(
            SearchHit(surah: s, verse: v, language: 'Urdu', text: v.urdu),
          );
        }
        if (hits.length >= limit) return hits;
      }
    }
    return hits;
  }
}

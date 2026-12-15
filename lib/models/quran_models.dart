import 'dart:convert';

/// One verse (ayah) with its Arabic text and the two bundled translations.
class Verse {
  final int number;
  final String arabic;
  final String english;
  final String urdu;

  const Verse({
    required this.number,
    required this.arabic,
    required this.english,
    required this.urdu,
  });
}

/// One chapter (surah) of the Quran.
class Surah {
  final int number;
  final String arabicName;
  final String transliteration;
  final String englishMeaning;
  final String urduMeaning;
  final String revelationType; // "meccan" or "medinan"
  final List<Verse> verses;

  const Surah({
    required this.number,
    required this.arabicName,
    required this.transliteration,
    required this.englishMeaning,
    required this.urduMeaning,
    required this.revelationType,
    required this.verses,
  });

  int get totalVerses => verses.length;

  String get revelationLabel =>
      revelationType.toLowerCase() == 'medinan' ? 'Medinan' : 'Meccan';
}

/// A verse found by the search screen.
class SearchHit {
  final Surah surah;
  final Verse verse;
  final String language; // "English" or "Urdu"
  final String text;

  const SearchHit({
    required this.surah,
    required this.verse,
    required this.language,
    required this.text,
  });
}

/// Parses the two bundled JSON files into [Surah] objects.
///
/// [raw] is `[englishJson, urduJson]`. Both files contain the same Arabic
/// text; this function verifies that the two files line up and throws a
/// [FormatException] if they do not, so corrupted data is never shown.
/// Top-level so it can run inside `compute()`.
List<Surah> parseQuranJson(List<String> raw) {
  final en = jsonDecode(raw[0]) as List<dynamic>;
  final ur = jsonDecode(raw[1]) as List<dynamic>;

  if (en.length != 114 || ur.length != 114) {
    throw const FormatException('Quran data must contain 114 surahs.');
  }

  final surahs = <Surah>[];
  for (var i = 0; i < en.length; i++) {
    final e = en[i] as Map<String, dynamic>;
    final u = ur[i] as Map<String, dynamic>;
    final ev = e['verses'] as List<dynamic>;
    final uv = u['verses'] as List<dynamic>;

    if (e['id'] != u['id'] || ev.length != uv.length) {
      throw FormatException('Quran data mismatch in surah ${e['id']}.');
    }

    final verses = <Verse>[];
    for (var j = 0; j < ev.length; j++) {
      final a = ev[j] as Map<String, dynamic>;
      final b = uv[j] as Map<String, dynamic>;
      if (a['text'] != b['text']) {
        throw FormatException('Arabic text mismatch at ${e['id']}:${a['id']}.');
      }
      verses.add(
        Verse(
          number: a['id'] as int,
          arabic: a['text'] as String,
          english: a['translation'] as String,
          urdu: b['translation'] as String,
        ),
      );
    }

    surahs.add(
      Surah(
        number: e['id'] as int,
        arabicName: e['name'] as String,
        transliteration: e['transliteration'] as String,
        englishMeaning: (e['translation'] ?? '') as String,
        urduMeaning: (u['translation'] ?? '') as String,
        revelationType: (e['type'] ?? 'meccan') as String,
        verses: verses,
      ),
    );
  }
  return surahs;
}

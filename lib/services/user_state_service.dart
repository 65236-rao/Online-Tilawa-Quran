import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A saved bookmark: surah number + verse number.
class BookmarkRef {
  final int surah;
  final int verse;
  const BookmarkRef(this.surah, this.verse);

  String get key => '$surah:$verse';

  static BookmarkRef? tryParse(String s) {
    final parts = s.split(':');
    if (parts.length != 2) return null;
    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    if (a == null || b == null) return null;
    return BookmarkRef(a, b);
  }
}

/// Reader preferences, bookmarks and "last read" position.
/// Stored only on the device (SharedPreferences). Nothing is sent anywhere.
class UserStateService extends ChangeNotifier {
  UserStateService._();
  static final UserStateService instance = UserStateService._();

  static const _kBookmarks = 'bookmarks_v1';
  static const _kLastSurah = 'last_surah_v1';
  static const _kLastVerse = 'last_verse_v1';
  static const _kShowEnglish = 'show_english_v1';
  static const _kShowUrdu = 'show_urdu_v1';
  static const _kFontSize = 'arabic_font_size_v1';
  static const _kWelcomeSeen = 'welcome_seen_v1';
  static const _kRememberEmail = 'remember_email_v1';
  static const _kDailyDate = 'daily_date_v1';
  static const _kDailyCount = 'daily_count_v1';
  static const _kThemeMode = 'theme_mode_v1';

  /// Daily reading goal, in ayahs.
  static const int dailyGoal = 10;

  SharedPreferences? _prefs;
  List<String> _bookmarkKeys = <String>[];

  int? lastSurah;
  int? lastVerse;
  bool showEnglish = true;
  bool showUrdu = true;
  double arabicFontSize = 30;
  bool welcomeSeen = false;
  String rememberedEmail = ''; // email only, never a password
  String _dailyDate = '';
  int _dailyCount = 0;
  ThemeMode themeMode = ThemeMode.light;

  Future<void> init() async {
    try {
      final p = await SharedPreferences.getInstance();
      _prefs = p;
      _bookmarkKeys = List<String>.from(p.getStringList(_kBookmarks) ?? []);
      lastSurah = p.getInt(_kLastSurah);
      lastVerse = p.getInt(_kLastVerse);
      showEnglish = p.getBool(_kShowEnglish) ?? true;
      showUrdu = p.getBool(_kShowUrdu) ?? true;
      arabicFontSize = p.getDouble(_kFontSize) ?? 30;
      welcomeSeen = p.getBool(_kWelcomeSeen) ?? false;
      rememberedEmail = p.getString(_kRememberEmail) ?? '';
      _dailyDate = p.getString(_kDailyDate) ?? '';
      _dailyCount = p.getInt(_kDailyCount) ?? 0;
      final savedTheme = p.getString(_kThemeMode);
      themeMode = switch (savedTheme) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
    } catch (e) {
      debugPrint('Could not load saved settings: $e');
    }
  }

  bool get hasLastRead => lastSurah != null && lastVerse != null;

  List<BookmarkRef> get bookmarks =>
      _bookmarkKeys.map(BookmarkRef.tryParse).whereType<BookmarkRef>().toList();

  bool isBookmarked(int surah, int verse) =>
      _bookmarkKeys.contains('$surah:$verse');

  /// Returns true if the verse is now bookmarked.
  bool toggleBookmark(int surah, int verse) {
    final key = '$surah:$verse';
    final nowBookmarked = !_bookmarkKeys.contains(key);
    if (nowBookmarked) {
      _bookmarkKeys.insert(0, key);
    } else {
      _bookmarkKeys.remove(key);
    }
    _prefs?.setStringList(_kBookmarks, _bookmarkKeys);
    notifyListeners();
    return nowBookmarked;
  }

  String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  /// Ayahs read today (counted as the reader moves forward through a surah).
  int get readToday => _dailyDate == _today() ? _dailyCount : 0;

  void _addRead(int n) {
    if (n <= 0) return;
    final t = _today();
    if (_dailyDate != t) {
      _dailyDate = t;
      _dailyCount = 0;
    }
    _dailyCount += n;
    _prefs?.setString(_kDailyDate, _dailyDate);
    _prefs?.setInt(_kDailyCount, _dailyCount);
  }

  void setLastRead(int surah, int verse) {
    if (lastSurah == surah && lastVerse == verse) return;
    final prevSurah = lastSurah, prevVerse = lastVerse;
    if (prevSurah == surah && prevVerse != null) {
      // Moving forward in the same surah; cap jumps so skipping ahead
      // does not count as reading.
      if (verse > prevVerse) _addRead((verse - prevVerse).clamp(0, 10).toInt());
    } else {
      _addRead(1);
    }
    lastSurah = surah;
    lastVerse = verse;
    _prefs?.setInt(_kLastSurah, surah);
    _prefs?.setInt(_kLastVerse, verse);
    notifyListeners();
  }

  void setWelcomeSeen() {
    welcomeSeen = true;
    _prefs?.setBool(_kWelcomeSeen, true);
  }

  /// Remembers the email for the login form ('' forgets it).
  void setRememberedEmail(String email) {
    rememberedEmail = email;
    if (email.isEmpty) {
      _prefs?.remove(_kRememberEmail);
    } else {
      _prefs?.setString(_kRememberEmail, email);
    }
  }

  void setShowEnglish(bool value) {
    showEnglish = value;
    _prefs?.setBool(_kShowEnglish, value);
    notifyListeners();
  }

  void setShowUrdu(bool value) {
    showUrdu = value;
    _prefs?.setBool(_kShowUrdu, value);
    notifyListeners();
  }

  void setArabicFontSize(double value) {
    arabicFontSize = value;
    _prefs?.setDouble(_kFontSize, value);
    notifyListeners();
  }

  void setThemeMode(ThemeMode value) {
    themeMode = value;
    final saved = switch (value) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    _prefs?.setString(_kThemeMode, saved);
    notifyListeners();
  }
}

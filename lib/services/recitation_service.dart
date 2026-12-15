import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Reciter {
  final String id; // folder name on everyayah.com
  final String name;
  const Reciter(this.id, this.name);
}

/// Verse-by-verse Quran recitation (streams audio from everyayah.com).
/// Needs an internet connection; the text reader still works offline.
class RecitationService extends ChangeNotifier {
  RecitationService._();
  static final RecitationService instance = RecitationService._();

  static const List<Reciter> reciters = [
    Reciter('Alafasy_128kbps', 'Mishary Rashid Alafasy'),
    Reciter('Abdul_Basit_Murattal_192kbps', 'Abdul Basit (Murattal)'),
    Reciter('Husary_128kbps', 'Mahmoud Khalil Al-Husary'),
    Reciter('Minshawy_Murattal_128kbps', 'Mohamed Siddiq Al-Minshawi'),
    Reciter('Abdurrahmaan_As-Sudais_192kbps', 'Abdur-Rahman As-Sudais'),
  ];
  static const _kReciter = 'reciter_v1';

  AudioPlayer? _player; // created on first use so app start can never fail
  int _token = 0; // ignores results of a play request that was replaced
  int _total = 0;
  bool _advancing = false;
  bool _sawReady =
      false; // current verse really started (ignores stale 'completed')

  Reciter reciter = reciters.first;
  int? surah;
  int? verse;
  bool playing = false;
  bool loading = false;
  String? error;

  Future<void> init() async {
    try {
      final p = await SharedPreferences.getInstance();
      final id = p.getString(_kReciter);
      reciter = reciters.firstWhere(
        (r) => r.id == id,
        orElse: () => reciters.first,
      );
    } catch (_) {}
  }

  bool isCurrent(int s, int v) => surah == s && verse == v;
  bool get isActive => verse != null;

  String _url(int s, int v) =>
      'https://everyayah.com/data/${reciter.id}/'
      '${s.toString().padLeft(3, '0')}${v.toString().padLeft(3, '0')}.mp3';

  AudioPlayer _ensure() {
    final existing = _player;
    if (existing != null) return existing;
    final p = AudioPlayer();
    _player = p;
    p.playerStateStream.listen(_onState);
    return p;
  }

  void _onState(PlayerState st) {
    if (st.processingState == ProcessingState.ready) _sawReady = true;
    if (st.processingState == ProcessingState.completed) {
      // A 'completed' that arrives before this verse was ready is left over
      // from the previous verse: ignore it.
      if (_sawReady) _onCompleted();
      return;
    }
    loading =
        st.processingState == ProcessingState.loading ||
        st.processingState == ProcessingState.buffering;
    playing = st.playing;
    notifyListeners();
  }

  void _onCompleted() {
    if (_advancing) return;
    _sawReady = false;
    final s = surah, v = verse;
    if (s != null && v != null && v < _total) {
      _advancing = true;
      _play(s, v + 1).whenComplete(() => _advancing = false);
    } else {
      surah = null;
      verse = null;
      playing = false;
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _play(int s, int v) async {
    final token = ++_token;
    surah = s;
    verse = v;
    error = null;
    loading = true;
    playing = false;
    notifyListeners();
    try {
      final p = _ensure();
      _sawReady = false;
      // Reset first: after a verse ends the player still says "playing",
      // which would make the next play() do nothing (silent verses).
      await p.stop();
      if (token != _token) return;
      await p.setUrl(_url(s, v));
      if (token != _token) return;
      unawaited(p.play()); // completes only when the verse ends
    } catch (_) {
      if (token != _token) return;
      error = 'Could not play the recitation. Please check your internet connection.';
      loading = false;
      playing = false;
      notifyListeners();
    }
  }

  /// Tap on a verse: play it, pause it, or resume it. Continues to the next
  /// verses until the end of the surah.
  Future<void> toggleVerse(int s, int v, int totalVerses) async {
    if (isCurrent(s, v)) {
      final p = _player;
      if (p == null) return;
      if (playing) {
        await p.pause();
      } else if (!loading) {
        unawaited(p.play());
      }
      return;
    }
    _total = totalVerses;
    await _play(s, v);
  }

  Future<void> playSurah(int s, int totalVerses) async {
    _total = totalVerses;
    await _play(s, 1);
  }

  Future<void> stop() async {
    _token++;
    try {
      await _player?.stop();
    } catch (_) {}
    surah = null;
    verse = null;
    playing = false;
    loading = false;
    notifyListeners();
  }

  Future<void> setReciter(Reciter r) async {
    reciter = r;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kReciter, r.id);
    } catch (_) {}
    final s = surah, v = verse; // restart current verse with the new voice
    if (s != null && v != null) await _play(s, v);
  }
}

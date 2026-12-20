import '../firebase/fb.dart';

class ApiActivityService {
  ApiActivityService._();

  static final ApiActivityService instance = ApiActivityService._();

  Future<void> recordReading({
    required int surah,
    required int ayahCount,
    int ayahFrom = 1,
    int ayahTo = 1,
    double duration = 0,
    String? date,
  }) async {
    await Fb.insert('reading_sessions', {
      'user_id': await Fb.myId(),
      'surah_number': surah,
      'ayah_start': ayahFrom,
      'ayah_end': ayahTo,
      'ayahs_read': ayahCount,
      'duration_seconds': duration.round(),
      'activity_date': date ?? Fb.today(),
    });
  }

  Future<void> recordListening({
    required int surah,
    int ayahFrom = 1,
    int ayahTo = 1,
    String reciter = '',
    double duration = 0,
    String? date,
  }) async {
    await Fb.insert('listening_sessions', {
      'user_id': await Fb.myId(),
      'surah_number': surah,
      'ayah_number': ayahFrom,
      'reciter_name': reciter,
      'duration_seconds': duration.round(),
      'activity_date': date ?? Fb.today(),
    });
  }

  Future<Map<String, dynamic>> getSummary() async {
    final me = await Fb.myId();
    final reading = await Fb.where('reading_sessions', 'user_id', me);
    final listening = await Fb.where('listening_sessions', 'user_id', me);
    final today = Fb.today();
    int sum(Iterable<Map<String, dynamic>> r, String k) =>
        r.fold(0, (s, x) => s + Fb.toInt(x[k]));
    return {
      'ayahs_read': sum(reading, 'ayahs_read'),
      'reading_sessions': reading.length,
      'listening_sessions': listening.length,
      'listening_seconds': sum(listening, 'duration_seconds'),
      'today_ayahs':
          sum(reading.where((r) => r['activity_date'] == today), 'ayahs_read'),
    };
  }
}

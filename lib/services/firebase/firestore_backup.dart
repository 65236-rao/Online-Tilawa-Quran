import 'dart:convert';

import 'fb.dart';

/// Exports every app collection as one JSON document (admin backup).
class FirestoreBackup {
  static const collections = [
    'users', 'courses', 'enrollments', 'lessons', 'lesson_materials',
    'assignments', 'submissions', 'attendance', 'quizzes', 'quiz_attempts',
    'course_requests', 'notifications', 'broadcasts', 'lesson_progress',
    'reading_sessions', 'listening_sessions', 'activity_log', 'counters',
  ];

  static Future<String> exportAll() async {
    final out = <String, dynamic>{
      'generated_at': Fb.nowIso(),
      'project': 'tilawa-quran-app-rao',
    };
    for (final c in collections) {
      final snap = await Fb.col(c).get();
      out[c] = {for (final d in snap.docs) d.id: d.data()};
    }
    return const JsonEncoder.withIndent('  ').convert(out);
  }
}

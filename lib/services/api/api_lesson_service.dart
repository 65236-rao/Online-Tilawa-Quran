import 'dart:convert';
import 'dart:io' show File;

import '../firebase/fb.dart';

class ApiLessonService {
  ApiLessonService._();

  static final ApiLessonService instance = ApiLessonService._();

  static int _byOrder(Map<String, dynamic> a, Map<String, dynamic> b) {
    final o = Fb.toInt(a['lesson_order']).compareTo(Fb.toInt(b['lesson_order']));
    return o != 0 ? o : Fb.byIdAsc(a, b);
  }

  Future<List<Map<String, dynamic>>> getLessons(int courseId) async {
    await Fb.myId(); // must be signed in
    final rows = await Fb.where('lessons', 'course_id', courseId);
    rows.sort(_byOrder);
    final course = await Fb.getById('courses', courseId);
    return [
      for (final l in rows)
        {...l, 'lesson_id': l['id'], 'course_title': course?['title'] ?? ''},
    ];
  }

  Future<void> _checkCourseOwner(int courseId) async {
    final role = await Fb.myRole();
    if (role == 'admin') return;
    if (role != 'teacher') throw Exception('Only teachers can manage lessons.');
    final c = await Fb.getById('courses', courseId);
    if (c == null) throw Exception('Course not found.');
    if (Fb.toInt(c['teacher_id']) != await Fb.myId()) {
      throw Exception('You can only manage lessons of your own courses.');
    }
  }

  Future<Map<String, dynamic>> addLesson({
    required int courseId,
    required String title,
    String? description,
    String? content,
    required int lessonOrder,
  }) async {
    await _checkCourseOwner(courseId);
    if (title.trim().isEmpty) throw Exception('Lesson title is required.');
    final row = await Fb.insert('lessons', {
      'course_id': courseId,
      'title': title.trim(),
      'description': description ?? '',
      'content': content ?? '',
      'lesson_order': lessonOrder,
    });
    await Fb.log('lesson_added', 'Added lesson "${title.trim()}"');
    return {
      'success': true,
      'message': 'Lesson added successfully.',
      'lesson': row,
      'id': row['id'],
      'lesson_id': row['id'],
    };
  }

  Future<Map<String, dynamic>> updateLesson({
    required int lessonId,
    required String title,
    String? description,
    String? content,
    required int lessonOrder,
  }) async {
    final l = await Fb.getById('lessons', lessonId);
    if (l == null) throw Exception('Lesson not found.');
    await _checkCourseOwner(Fb.toInt(l['course_id']));
    await Fb.update('lessons', lessonId, {
      'title': title.trim(),
      'description': description ?? '',
      'content': content ?? '',
      'lesson_order': lessonOrder,
      'updated_at': Fb.nowIso(),
    });
    return {'success': true, 'message': 'Lesson updated successfully.'};
  }

  Future<void> deleteLesson(int lessonId) async {
    final l = await Fb.getById('lessons', lessonId);
    if (l == null) return;
    await _checkCourseOwner(Fb.toInt(l['course_id']));
    await Fb.delete('lessons', lessonId);
    await Fb.deleteWhere('lesson_materials', 'lesson_id', lessonId);
    await Fb.deleteWhere('lesson_progress', 'lesson_id', lessonId);
    await Fb.log('lesson_deleted', 'Deleted lesson "${l['title']}"');
  }

  // Lesson Materials

  Future<List<Map<String, dynamic>>> getLessonMaterials(int lessonId) async {
    await Fb.myId();
    final rows = await Fb.where('lesson_materials', 'lesson_id', lessonId);
    rows.sort(Fb.byIdAsc);
    return rows;
  }

  Future<Map<String, dynamic>> addLessonMaterial({
    required int lessonId,
    required String type,
    required String title,
    String? url,
    String? filePath,
  }) async {
    final l = await Fb.getById('lessons', lessonId);
    if (l == null) throw Exception('Lesson not found.');
    await _checkCourseOwner(Fb.toInt(l['course_id']));
    final row = await Fb.insert('lesson_materials', {
      'lesson_id': lessonId,
      'type': type,
      'title': title.trim(),
      'url': url,
      'file_path': filePath,
    });
    return {'success': true, 'message': 'Material added.', 'material': row};
  }

  Future<void> reorderLessons({
    required int courseId,
    required List<int> lessonIds,
  }) async {
    await _checkCourseOwner(courseId);
    final batch = Fb.db.batch();
    for (var i = 0; i < lessonIds.length; i++) {
      batch.update(Fb.col('lessons').doc('${lessonIds[i]}'), {
        'lesson_order': i + 1,
      });
    }
    await batch.commit();
  }

  /// Files are stored inside Firestore as a data: link (max ~700 KB),
  /// because Firebase Storage needs a paid plan.
  Future<Map<String, dynamic>> uploadLessonMaterial({
    required int lessonId,
    required String filePath,
    required String fileName,
    String? title,
  }) async {
    final bytes = await File(filePath).readAsBytes();
    if (bytes.length > 700 * 1024) {
      throw Exception(
          'File is too large (max 700 KB). Upload it to Google Drive and add the link instead.');
    }
    final ext = fileName.split('.').last.toLowerCase();
    const mimes = {
      'pdf': 'application/pdf',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'mp3': 'audio/mpeg',
      'm4a': 'audio/mp4',
      'mp4': 'video/mp4',
    };
    final mime = mimes[ext] ?? 'application/octet-stream';
    final type = ext == 'pdf'
        ? 'pdf'
        : mime.startsWith('image')
            ? 'image'
            : mime.startsWith('audio')
                ? 'audio'
                : mime.startsWith('video')
                    ? 'video'
                    : 'file';
    return addLessonMaterial(
      lessonId: lessonId,
      type: type,
      title: (title ?? fileName).trim().isEmpty ? fileName : title!,
      url: 'data:$mime;base64,${base64Encode(bytes)}',
      filePath: fileName,
    );
  }

  Future<void> deleteLessonMaterial(int materialId) async {
    final m = await Fb.getById('lesson_materials', materialId);
    if (m == null) return;
    final l = await Fb.getById('lessons', Fb.toInt(m['lesson_id']));
    if (l != null) await _checkCourseOwner(Fb.toInt(l['course_id']));
    await Fb.delete('lesson_materials', materialId);
  }
}

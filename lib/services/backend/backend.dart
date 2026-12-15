import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Single entry point for all backend (Firestore) calls.
/// Usage: `Backend.instance.courses.watchPublished()`
class Backend {
  Backend._();
  static final Backend instance = Backend._();

  final FirebaseFirestore db = FirebaseFirestore.instance;
  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  late final users = UsersApi(this);
  late final courses = CoursesApi(this);
  late final enrollments = EnrollmentsApi(this);
  late final assignments = AssignmentsApi(this);
  late final attendance = AttendanceApi(this);
  late final quizzes = QuizzesApi(this);
  late final state = UserStateApi(this);
}

Map<String, dynamic> _withId(DocumentSnapshot<Map<String, dynamic>> d) => {
  ...?d.data(),
  'id': d.id,
};

List<Map<String, dynamic>> _list(QuerySnapshot<Map<String, dynamic>> q) =>
    q.docs.map(_withId).toList();

// ───────────────────────── Users ─────────────────────────
class UsersApi {
  UsersApi(this._b);
  final Backend _b;
  DocumentReference<Map<String, dynamic>> _ref(String id) =>
      _b.db.collection('users').doc(id);

  /// Call right after sign-up / first login. Always creates a 'student'.
  Future<void> ensureProfile(User user, {String? name}) async {
    final ref = _ref(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    await ref.set({
      'name': name ?? user.displayName ?? '',
      'email': user.email ?? '',
      'role': 'student',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> get(String id) async {
    final s = await _ref(id).get();
    return s.exists ? _withId(s) : null;
  }

  Future<String> myRole() async =>
      (await get(_b.uid!))?['role'] as String? ?? 'student';

  /// Role can NOT be changed here (rules block it).
  Future<void> updateProfile(Map<String, dynamic> data) =>
      _ref(_b.uid!).update(data..remove('role'));

  /// Removes the profile, synced reading state and enrollments of the
  /// signed-in user (call before deleting the login account).
  Future<void> deleteMyData() async {
    final id = _b.uid;
    if (id == null) return;
    final batch = _b.db.batch();
    final enrolled = await _b.db
        .collection('enrollments')
        .where('studentId', isEqualTo: id)
        .get();
    for (final d in enrolled.docs) {
      batch.delete(d.reference);
    }
    final attempts = await _b.db
        .collection('quizAttempts')
        .where('studentId', isEqualTo: id)
        .get();
    for (final d in attempts.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_ref(id).collection('state').doc('main'));
    batch.delete(_ref(id));
    await batch.commit();
  }

  /// Teacher: all students
  Future<List<Map<String, dynamic>>> students() async => _list(
    await _b.db.collection('users').where('role', isEqualTo: 'student').get(),
  );
}

// ───────────────────────── Courses ─────────────────────────
class CoursesApi {
  CoursesApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('courses');

  Stream<List<Map<String, dynamic>>> watchPublished({String? category}) {
    Query<Map<String, dynamic>> q = _col.where('published', isEqualTo: true);
    if (category != null && category != 'All') {
      q = q.where('category', isEqualTo: category);
    }
    return q.snapshots().map(_list);
  }

  Stream<List<Map<String, dynamic>>> watchMine() =>
      _col.where('teacherId', isEqualTo: _b.uid).snapshots().map(_list);

  Future<List<Map<String, dynamic>>> lessons(String courseId) async => _list(
    await _col.doc(courseId).collection('lessons').orderBy('order').get(),
  );

  Future<String> create(Map<String, dynamic> data) async {
    final ref = await _col.add({
      ...data,
      'teacherId': _b.uid,
      'studentCount': 0,
      'published': data['published'] ?? false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(String id, Map<String, dynamic> data) =>
      _col.doc(id).update(data);
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> addLesson(String courseId, Map<String, dynamic> lesson) =>
      _col.doc(courseId).collection('lessons').add(lesson);

  Future<void> deleteLesson(String courseId, String lessonId) =>
      _col.doc(courseId).collection('lessons').doc(lessonId).delete();

  /// Deletes a course together with its lessons.
  Future<void> deleteWithLessons(String courseId) async {
    final lessons = await _col.doc(courseId).collection('lessons').get();
    final batch = _b.db.batch();
    for (final l in lessons.docs) {
      batch.delete(l.reference);
    }
    batch.delete(_col.doc(courseId));
    await batch.commit();
  }

  /// One course by id (students can read published courses only).
  Future<Map<String, dynamic>?> byId(String id) async {
    final s = await _col.doc(id).get();
    return s.exists ? _withId(s) : null;
  }
}

// ───────────────────────── Enrollments / progress ─────────────────────────
class EnrollmentsApi {
  EnrollmentsApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('enrollments');

  Future<void> enroll(String courseId) async {
    final id = '${courseId}_${_b.uid}';
    if ((await _col.doc(id).get()).exists) return; // keep existing progress
    final batch = _b.db.batch();
    batch.set(_col.doc(id), {
      'courseId': courseId,
      'studentId': _b.uid,
      'progress': 0.0,
      'lessonsCompleted': 0,
      'completedLessons': <String>[],
      'enrolledAt': FieldValue.serverTimestamp(),
    });
    batch.update(_b.db.collection('courses').doc(courseId), {
      'studentCount': FieldValue.increment(1),
    });
    await batch.commit();
  }

  Future<void> leave(String courseId) async {
    final ref = _col.doc('${courseId}_${_b.uid}');
    if (!(await ref.get()).exists) return;
    final batch = _b.db.batch();
    batch.delete(ref);
    batch.update(_b.db.collection('courses').doc(courseId), {
      'studentCount': FieldValue.increment(-1),
    });
    await batch.commit();
  }

  /// Student: stores which lessons are ticked off and the resulting progress.
  Future<void> setCompleted(
    String courseId,
    List<String> lessonIds,
    int totalLessons,
  ) => _col.doc('${courseId}_${_b.uid}').update({
    'completedLessons': lessonIds,
    'lessonsCompleted': lessonIds.length,
    'progress': totalLessons == 0
        ? 0.0
        : (lessonIds.length / totalLessons).clamp(0.0, 1.0),
  });

  Stream<List<Map<String, dynamic>>> watchMine() =>
      _col.where('studentId', isEqualTo: _b.uid).snapshots().map(_list);

  /// Teacher: students of one course
  Future<List<Map<String, dynamic>>> forCourse(String courseId) async =>
      _list(await _col.where('courseId', isEqualTo: courseId).get());

  /// Teacher updates a student's progress
  Future<void> setProgress(
    String courseId,
    String studentId, {
    required int completed,
    required int total,
  }) => _col.doc('${courseId}_$studentId').update({
    'lessonsCompleted': completed,
    'progress': total == 0 ? 0.0 : completed / total,
  });
}

// ───────────────────────── Assignments ─────────────────────────
class AssignmentsApi {
  AssignmentsApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('assignments');

  Stream<List<Map<String, dynamic>>> watchMine() => _col
      .where('teacherId', isEqualTo: _b.uid)
      .orderBy('dueDate')
      .snapshots()
      .map(_list);

  Stream<List<Map<String, dynamic>>> watchForCourse(String courseId) =>
      _col.where('courseId', isEqualTo: courseId).snapshots().map(_list);

  Future<String> create(Map<String, dynamic> data) async => (await _col.add({
    ...data, // title, courseId, dueDate (Timestamp), description
    'teacherId': _b.uid,
    'createdAt': FieldValue.serverTimestamp(),
  })).id;

  Future<void> update(String id, Map<String, dynamic> d) =>
      _col.doc(id).update(d);
  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> submit(String assignmentId, {String? text, String? fileUrl}) =>
      _col.doc(assignmentId).collection('submissions').doc(_b.uid).set({
        'studentId': _b.uid,
        'text': text,
        'fileUrl': fileUrl,
        'submittedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  /// Student: assignments of the courses I am enrolled in.
  Future<List<Map<String, dynamic>>> forCourses(List<String> courseIds) async {
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < courseIds.length; i += 30) {
      final chunk = courseIds.sublist(
        i,
        i + 30 > courseIds.length ? courseIds.length : i + 30,
      );
      out.addAll(_list(await _col.where('courseId', whereIn: chunk).get()));
    }
    return out;
  }

  /// Student: my own submission (with grade/feedback once marked), or null.
  Future<Map<String, dynamic>?> mySubmission(String assignmentId) async {
    final s = await _col
        .doc(assignmentId)
        .collection('submissions')
        .doc(_b.uid)
        .get();
    return s.exists ? _withId(s) : null;
  }

  Future<List<Map<String, dynamic>>> submissions(String assignmentId) async =>
      _list(await _col.doc(assignmentId).collection('submissions').get());

  Future<void> grade(
    String assignmentId,
    String studentId, {
    required num grade,
    String? feedback,
  }) => _col.doc(assignmentId).collection('submissions').doc(studentId).update({
    'grade': grade,
    'feedback': feedback,
  });
}

// ───────────────────────── Attendance ─────────────────────────
class AttendanceApi {
  AttendanceApi(this._b);
  final Backend _b;

  String _id(String courseId, DateTime d) =>
      '${courseId}_${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  /// records: { studentId: 'Present' | 'Absent' | 'Late' }
  Future<void> save(
    String courseId,
    DateTime date,
    Map<String, String> records,
  ) => _b.db.collection('attendance').doc(_id(courseId, date)).set({
    'courseId': courseId,
    'teacherId': _b.uid,
    'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
    'records': records,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<Map<String, String>> load(String courseId, DateTime date) async {
    final s = await _b.db
        .collection('attendance')
        .doc(_id(courseId, date))
        .get();
    final r = s.data()?['records'] as Map<String, dynamic>?;
    return r?.map((k, v) => MapEntry(k, v as String)) ?? {};
  }
}

// ───────────────────────── Quizzes ─────────────────────────
/// quizzes/{id}: { title, courseId, teacherId, questions: [
///   { text, options: [..], answerIndex } ] }
/// quizAttempts/{quizId_studentId}: { quizId, studentId, score, total, attempts }
class QuizzesApi {
  QuizzesApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('quizzes');
  CollectionReference<Map<String, dynamic>> get _attempts =>
      _b.db.collection('quizAttempts');

  /// Teacher: my quizzes
  Stream<List<Map<String, dynamic>>> watchMine() =>
      _col.where('teacherId', isEqualTo: _b.uid).snapshots().map(_list);

  /// Student: every quiz (the screen filters to my enrolled courses)
  Future<List<Map<String, dynamic>>> all() async => _list(await _col.get());

  Future<String> create(Map<String, dynamic> data) async => (await _col.add({
    ...data, // title, courseId, questions
    'teacherId': _b.uid,
    'createdAt': FieldValue.serverTimestamp(),
  })).id;

  Future<void> delete(String id) => _col.doc(id).delete();

  /// Student: stores the BEST score and counts attempts.
  Future<void> saveAttempt(
    String quizId, {
    required int score,
    required int total,
  }) async {
    final ref = _attempts.doc('${quizId}_${_b.uid}');
    final old = (await ref.get()).data();
    final best = (old?['score'] as num?)?.toInt() ?? -1;
    await ref.set({
      'quizId': quizId,
      'studentId': _b.uid,
      'score': score > best ? score : best,
      'total': total,
      'lastScore': score,
      'attempts': ((old?['attempts'] as num?)?.toInt() ?? 0) + 1,
      'takenAt': FieldValue.serverTimestamp(),
    });
  }

  /// Student: my results, keyed by quizId
  Future<Map<String, Map<String, dynamic>>> myAttempts() async {
    final q = await _attempts.where('studentId', isEqualTo: _b.uid).get();
    return {for (final d in q.docs) d.data()['quizId'] as String: _withId(d)};
  }

  /// Teacher: everyone's results for one quiz
  Future<List<Map<String, dynamic>>> attemptsFor(String quizId) async =>
      _list(await _attempts.where('quizId', isEqualTo: quizId).get());
}

// ───────────────────── Cloud sync of bookmarks / last read ─────────────────────
class UserStateApi {
  UserStateApi(this._b);
  final Backend _b;
  DocumentReference<Map<String, dynamic>> get _ref =>
      _b.db.collection('users').doc(_b.uid).collection('state').doc('main');

  Future<void> push({
    required List<String> bookmarks,
    int? lastSurah,
    int? lastVerse,
    bool? showEnglish,
    bool? showUrdu,
    double? fontSize,
  }) => _ref.set({
    'bookmarks': bookmarks,
    'lastSurah': lastSurah,
    'lastVerse': lastVerse,
    'showEnglish': showEnglish,
    'showUrdu': showUrdu,
    'arabicFontSize': fontSize,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  Future<Map<String, dynamic>?> pull() async => (await _ref.get()).data();
}

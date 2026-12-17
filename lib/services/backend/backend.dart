import 'dart:async';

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
  late final publicLessons = PublicLessonsApi(this);
  late final enrollments = EnrollmentsApi(this);
  late final assignments = AssignmentsApi(this);
  late final attendance = AttendanceApi(this);
  late final quizzes = QuizzesApi(this);
  late final courseRequests = CourseRequestsApi(this);
  late final state = UserStateApi(this);
}

Map<String, dynamic> _withId(DocumentSnapshot<Map<String, dynamic>> d) => {
  ...?d.data(),
  'id': d.id,
};

List<Map<String, dynamic>> _list(QuerySnapshot<Map<String, dynamic>> q) =>
    q.docs.map(_withId).toList();

Future<String> _myDisplayName(Backend backend) async {
  final id = backend.uid;
  if (id == null) throw StateError('A signed-in user is required.');
  final profile = await backend.db.collection('users').doc(id).get();
  final name = profile.data()?['name'];
  if (name is! String) {
    throw StateError('The signed-in user profile has no display name.');
  }
  return name;
}

Stream<List<Map<String, dynamic>>> _watchAssignedCourseDocuments(
  Backend backend,
  CollectionReference<Map<String, dynamic>> collection, {
  bool orderByDueDate = false,
}) {
  final controller = StreamController<List<Map<String, dynamic>>>();
  final subscriptions =
      <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
  final documentsByCourse = <String, List<Map<String, dynamic>>>{};
  final loadedCourses = <String>{};

  Future<void> start() async {
    try {
      final courses = await backend.courses.watchMine().first;
      final courseIds = courses.map((course) => course['id'] as String).toSet();
      if (controller.isClosed) return;
      if (courseIds.isEmpty) {
        controller.add([]);
        await controller.close();
        return;
      }

      for (final courseId in courseIds) {
        final subscription = collection
            .where('courseId', isEqualTo: courseId)
            .snapshots()
            .listen(
              (snapshot) {
                documentsByCourse[courseId] = _list(snapshot);
                loadedCourses.add(courseId);
                if (loadedCourses.length != courseIds.length ||
                    controller.isClosed) {
                  return;
                }
                final documents = documentsByCourse.values
                    .expand((rows) => rows)
                    .toList();
                if (orderByDueDate) {
                  documents.sort((a, b) {
                    final left = a['dueDate'];
                    final right = b['dueDate'];
                    if (left is Timestamp && right is Timestamp) {
                      return left.compareTo(right);
                    }
                    return 0;
                  });
                }
                controller.add(documents);
              },
              onError: (Object error, StackTrace stackTrace) {
                if (!controller.isClosed) {
                  controller.addError(error, stackTrace);
                }
              },
            );
        subscriptions.add(subscription);
      }
    } catch (error, stackTrace) {
      if (!controller.isClosed) {
        controller.addError(error, stackTrace);
        await controller.close();
      }
    }
  }

  controller.onCancel = () async {
    await Future.wait(
      subscriptions.map((subscription) => subscription.cancel()),
    );
  };
  unawaited(start());
  return controller.stream;
}

// ───────────────────────── Users ─────────────────────────
class UsersApi {
  UsersApi(this._b);
  final Backend _b;
  DocumentReference<Map<String, dynamic>> _ref(String id) =>
      _b.db.collection('users').doc(id);

  Stream<Map<String, dynamic>?> watchProfile(String id) =>
      _ref(id).snapshots().map((snapshot) {
        return snapshot.exists ? _withId(snapshot) : null;
      });

  Future<List<Map<String, dynamic>>> listByRole(String role) async => _list(
    await _b.db.collection('users').where('role', isEqualTo: role).get(),
  );

  Future<List<Map<String, dynamic>>> activeTeachers() async => _list(
    await _b.db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .where('status', isEqualTo: 'active')
        .get(),
  );

  Future<void> setStatus(String id, String status) async {
    const validStatuses = {'pending', 'active', 'inactive', 'rejected'};
    if (!validStatuses.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported account status');
    }
    await _ref(id).update({'status': status});
  }

  /// Call right after sign-up / first login. Always creates a 'student'.
  Future<void> ensureProfile(User user, {String? name}) async {
    final ref = _ref(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    await ref.set({
      'name': name ?? user.displayName ?? '',
      'email': user.email ?? '',
      'role': 'student',
      'status': 'pending',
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

  Stream<List<Map<String, dynamic>>> watchAll() =>
      _col.snapshots().map(_orderedCourses);

  Stream<List<Map<String, dynamic>>> watchPublished({String? category}) {
    Query<Map<String, dynamic>> q = _col.where('published', isEqualTo: true);
    if (category != null && category != 'All') {
      q = q.where('category', isEqualTo: category);
    }
    return q.snapshots().map(_orderedCourses);
  }

  Stream<List<Map<String, dynamic>>> watchMine() => _col
      .where('teacherId', isEqualTo: _b.uid)
      .snapshots()
      .map(_orderedCourses);

  Stream<List<Map<String, dynamic>>> watchLessons(String courseId) =>
      _col.doc(courseId).collection('lessons').snapshots().map(_orderedLessons);

  Future<List<Map<String, dynamic>>> lessons(String courseId) async =>
      _orderedLessons(await _col.doc(courseId).collection('lessons').get());

  Future<List<Map<String, dynamic>>> publishedLessons(String courseId) async =>
      _orderedLessons(
        await _col
            .doc(courseId)
            .collection('lessons')
            .where('published', isEqualTo: true)
            .get(),
      );

  Future<String> create(Map<String, dynamic> data) async {
    final ref = await _col.add({
      ...data,
      'imageUrl': data['imageUrl'] ?? '',
      'published': data['published'] == true,
      'order': data['order'] ?? 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    final ref = _col.doc(id);
    final snapshot = await ref.get();
    final existing = snapshot.data() ?? <String, dynamic>{};
    await ref.update({
      'imageUrl': existing['imageUrl'] ?? '',
      'published': existing['published'] == true,
      'order': (existing['order'] as num?)?.toInt() ?? 0,
      'teacherId': existing['teacherId'],
      'createdAt': existing['createdAt'] ?? FieldValue.serverTimestamp(),
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<String> addLesson(String courseId, Map<String, dynamic> lesson) async {
    final ref = await _col.doc(courseId).collection('lessons').add({
      ...lesson,
      'teacherId': lesson['teacherId'],
      'published': lesson['published'] == true,
      'order': lesson['order'] ?? 0,
      'reviewStatus':
          lesson['reviewStatus'] ??
          (lesson['published'] == true ? 'published' : 'draft'),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateLesson(
    String courseId,
    String lessonId,
    Map<String, dynamic> lesson,
  ) async {
    final ref = _col.doc(courseId).collection('lessons').doc(lessonId);
    final snapshot = await ref.get();
    final existing = snapshot.data() ?? <String, dynamic>{};
    await ref.update({
      'content': existing['content'] ?? '',
      'order': (existing['order'] as num?)?.toInt() ?? 0,
      'published': existing['published'] == true,
      'teacherId': existing['teacherId'],
      'reviewStatus':
          existing['reviewStatus'] ??
          (existing['published'] == true ? 'published' : 'approved'),
      'createdAt': existing['createdAt'] ?? FieldValue.serverTimestamp(),
      ...lesson,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitLesson(String courseId, String lessonId) =>
      _col.doc(courseId).collection('lessons').doc(lessonId).update({
        'reviewStatus': 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> deleteLesson(String courseId, String lessonId) =>
      _col.doc(courseId).collection('lessons').doc(lessonId).delete();

  Future<void> reorderLessons(
    String courseId,
    List<Map<String, dynamic>> lessons,
  ) async {
    final batch = _b.db.batch();
    final collection = _col.doc(courseId).collection('lessons');
    for (var index = 0; index < lessons.length; index++) {
      final lesson = lessons[index];
      batch.set(collection.doc(lesson['id'] as String), {
        'content': lesson['content'] ?? '',
        'published': lesson['published'] == true,
        'teacherId': lesson['teacherId'],
        'reviewStatus':
            lesson['reviewStatus'] ??
            (lesson['published'] == true ? 'published' : 'draft'),
        'createdAt': lesson['createdAt'] ?? FieldValue.serverTimestamp(),
        'order': index + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  /// Deletes a course together with its lessons.
  Future<void> deleteWithLessons(String courseId) async {
    final course = _col.doc(courseId);
    final snapshot = await course.get();
    if (!snapshot.exists) return;
    if (snapshot.data()?['deleting'] != true) {
      await course.update({
        'deleting': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    final lessonCollection = course.collection('lessons');
    while (true) {
      final page = await lessonCollection
          .orderBy(FieldPath.documentId)
          .limit(450)
          .get();
      if (page.docs.isEmpty) break;
      final batch = _b.db.batch();
      for (final lesson in page.docs) {
        batch.delete(lesson.reference);
      }
      await batch.commit();
    }
    await course.delete();
  }

  /// One course by id (students can read published courses only).
  Future<Map<String, dynamic>?> byId(String id) async {
    final s = await _col.doc(id).get();
    return s.exists ? _withId(s) : null;
  }

  List<Map<String, dynamic>> _orderedCourses(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final courses = _list(snapshot);
    courses.sort(
      (a, b) => ((a['order'] as num?)?.toInt() ?? 0).compareTo(
        (b['order'] as num?)?.toInt() ?? 0,
      ),
    );
    return courses;
  }

  List<Map<String, dynamic>> _orderedLessons(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final lessons = _list(snapshot);
    lessons.sort(
      (a, b) => ((a['order'] as num?)?.toInt() ?? 0).compareTo(
        (b['order'] as num?)?.toInt() ?? 0,
      ),
    );
    return lessons;
  }
}

class PublicLessonsApi {
  PublicLessonsApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('publicLessons');

  Stream<List<Map<String, dynamic>>> watchPublished() =>
      _col.where('published', isEqualTo: true).snapshots().map((snapshot) {
        final lessons = _list(snapshot);
        lessons.sort(
          (a, b) => ((a['order'] as num?)?.toInt() ?? 0).compareTo(
            (b['order'] as num?)?.toInt() ?? 0,
          ),
        );
        return lessons;
      });

  Stream<List<Map<String, dynamic>>> watchAll() =>
      _col.snapshots().map((snapshot) {
        final lessons = _list(snapshot);
        lessons.sort(
          (a, b) => ((a['order'] as num?)?.toInt() ?? 0).compareTo(
            (b['order'] as num?)?.toInt() ?? 0,
          ),
        );
        return lessons;
      });

  Future<String> create(Map<String, dynamic> data) async => (await _col.add({
    ...data,
    'published': data['published'] == true,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  })).id;

  Future<void> update(String id, Map<String, dynamic> data) =>
      _col.doc(id).update({...data, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> delete(String id) => _col.doc(id).delete();
}

// ───────────────────────── Enrollments / progress ─────────────────────────
class EnrollmentsApi {
  EnrollmentsApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('enrollments');

  Future<void> enroll(String courseId) async {
    final uid = _b.uid;
    if (uid == null) throw StateError('A signed-in user is required.');
    final studentName = await _myDisplayName(_b);
    final id = '${courseId}_$uid';
    final ref = _col.doc(id);
    final existing = await ref.get();
    if (existing.exists) {
      if (existing.data()?['status'] != 'rejected') return;
      await ref.delete();
    }
    final batch = _b.db.batch();
    batch.set(ref, {
      'courseId': courseId,
      'studentId': uid,
      'studentName': studentName,
      'status': 'pending',
      'progress': 0.0,
      'lessonsCompleted': 0,
      'completedLessons': <String>[],
      'enrolledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> leave(String courseId) async {
    final ref = _col.doc('${courseId}_${_b.uid}');
    if (!(await ref.get()).exists) return;
    await ref.delete();
  }

  Future<Map<String, dynamic>?> getForCourse(String courseId) async {
    final snapshot = await _col.doc('${courseId}_${_b.uid}').get();
    return snapshot.exists ? _withId(snapshot) : null;
  }

  Stream<List<Map<String, dynamic>>> watchPending() =>
      _col.where('status', isEqualTo: 'pending').snapshots().map(_list);

  Stream<List<Map<String, dynamic>>> watchAll() =>
      _col.snapshots().map(_list);

  Future<void> review(String id, String status) async {
    if (!{'approved', 'rejected'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported review status');
    }
    await _col.doc(id).update({
      'status': status,
      'reviewedBy': _b.uid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Student: stores which lessons are ticked off and the resulting progress.
  Future<void> setCompleted(
    String courseId,
    List<String> lessonIds,
    int totalLessons, {
    String? lastLessonId,
  }) {
    if (totalLessons < 0 ||
        lessonIds.length > totalLessons ||
        lessonIds.toSet().length != lessonIds.length) {
      throw ArgumentError('Lesson progress is inconsistent.');
    }
    return _col.doc('${courseId}_${_b.uid}').update({
      'completedLessons': lessonIds,
      'lessonsCompleted': lessonIds.length,
      'totalLessons': totalLessons,
      'progress': totalLessons == 0
          ? 0.0
          : (lessonIds.length / totalLessons).clamp(0.0, 1.0),
      'lastLessonId': lastLessonId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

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
  }) {
    if (total < 0 || completed < 0 || completed > total) {
      throw ArgumentError('Completed lessons must be between zero and total.');
    }
    return _col.doc('${courseId}_$studentId').update({
      'lessonsCompleted': completed,
      'totalLessons': total,
      'progress': total == 0 ? 0.0 : completed / total,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

// ───────────────────────── Assignments ─────────────────────────
class AssignmentsApi {
  AssignmentsApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('assignments');

  Stream<List<Map<String, dynamic>>> watchMine() =>
      _watchAssignedCourseDocuments(_b, _col, orderByDueDate: true);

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

  Future<void> submit(
    String assignmentId, {
    String? text,
    String? fileUrl,
  }) async {
    final uid = _b.uid;
    if (uid == null) throw StateError('A signed-in user is required.');
    await _col.doc(assignmentId).collection('submissions').doc(uid).set({
      'studentId': uid,
      'studentName': await _myDisplayName(_b),
      'text': text,
      'fileUrl': fileUrl,
      'submittedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Student: assignments of the courses I am enrolled in.
  Future<List<Map<String, dynamic>>> forCourses(List<String> courseIds) async {
    final out = <Map<String, dynamic>>[];
    for (final courseId in courseIds.toSet()) {
      out.addAll(
        _list(await _col.where('courseId', isEqualTo: courseId).get()),
      );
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
      _watchAssignedCourseDocuments(_b, _col);

  Future<List<Map<String, dynamic>>> forCourses(List<String> courseIds) async {
    final quizzes = <Map<String, dynamic>>[];
    for (final courseId in courseIds.toSet()) {
      quizzes.addAll(
        _list(await _col.where('courseId', isEqualTo: courseId).get()),
      );
    }
    return quizzes;
  }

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
    final uid = _b.uid;
    if (uid == null) throw StateError('A signed-in user is required.');
    if (score < 0 || total <= 0 || score > total) {
      throw ArgumentError('Quiz score must be within the quiz total.');
    }
    final ref = _attempts.doc('${quizId}_$uid');
    final old = (await ref.get()).data();
    final best = (old?['score'] as num?)?.toInt() ?? -1;
    await ref.set({
      'quizId': quizId,
      'studentId': uid,
      'studentName': await _myDisplayName(_b),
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

// ───────────────────────── Course Requests ─────────────────────────
/// courseRequests/{id}: { title, description, level, teacherId, teacherName,
/// status ('pending'|'approved'|'rejected'), createdAt, reviewedBy, reviewedAt, courseId }
class CourseRequestsApi {
  CourseRequestsApi(this._b);
  final Backend _b;
  CollectionReference<Map<String, dynamic>> get _col =>
      _b.db.collection('courseRequests');

  /// Teacher: submit a new course proposal.
  Future<String> submit({
    required String title,
    required String description,
    required String level,
  }) async {
    final uid = _b.uid;
    if (uid == null) throw StateError('A signed-in user is required.');
    final profile = await _b.db.collection('users').doc(uid).get();
    final data = profile.data() ?? <String, dynamic>{};
    final ref = await _col.add({
      'title': title.trim(),
      'description': description.trim(),
      'level': level.trim(),
      'teacherId': uid,
      'teacherName': (data['name'] ?? data['email'] ?? uid).toString(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Teacher: my own course requests.
  Stream<List<Map<String, dynamic>>> watchMine() =>
      _col
          .where('teacherId', isEqualTo: _b.uid)
          .snapshots()
          .map(_list);

  /// Admin: all course requests.
  Stream<List<Map<String, dynamic>>> watchAll() =>
      _col.snapshots().map(_list);

  /// Admin: approve or reject a request. When approved, creates a course
  /// and assigns the requesting teacher.
  Future<void> review(String id, String status) async {
    if (!{'approved', 'rejected'}.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unsupported review status');
    }
    final snap = await _col.doc(id).get();
    if (!snap.exists) throw StateError('Course request not found.');
    final data = snap.data()!;
    if (data['status'] != 'pending') {
      throw StateError('This request has already been reviewed.');
    }
    final updates = <String, dynamic>{
      'status': status,
      'reviewedBy': _b.uid,
      'reviewedAt': FieldValue.serverTimestamp(),
    };
    if (status == 'approved') {
      final courseRef = await _b.db.collection('courses').add({
        'title': data['title'],
        'description': data['description'],
        'level': data['level'],
        'category': data['level'],
        'published': false,
        'order': 0,
        'teacherId': data['teacherId'],
        'teacherName': data['teacherName'],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      updates['courseId'] = courseRef.id;
    }
    await _col.doc(id).update(updates);
  }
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

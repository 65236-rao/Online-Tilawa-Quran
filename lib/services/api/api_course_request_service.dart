import '../firebase/fb.dart';

class ApiCourseRequestService {
  ApiCourseRequestService._();

  static final instance = ApiCourseRequestService._();

  Future<List<Map<String, dynamic>>> _join(
    List<Map<String, dynamic>> rows,
  ) async {
    final users = await Fb.usersById(rows.map((r) => r['teacher_id']));
    rows.sort(Fb.byIdDesc);
    return [
      for (final r in rows)
        {
          ...r,
          'teacher_name': users[Fb.toInt(r['teacher_id'])]?['full_name'] ?? 'Teacher',
          'teacher_email': users[Fb.toInt(r['teacher_id'])]?['email'] ?? '',
        },
    ];
  }

  Future<String> submitRequest({
    required String title,
    required String description,
    required String level,
  }) async {
    await Fb.requireRole(['teacher']);
    if (title.trim().isEmpty) throw Exception('Course title is required.');
    await Fb.insert('course_requests', {
      'teacher_id': await Fb.myId(),
      'title': title.trim(),
      'description': description.trim(),
      'level': level,
      'status': 'pending',
    });
    await Fb.log('course_request', 'Requested new course "${title.trim()}"');
    return 'Request submitted successfully.';
  }

  Future<List<Map<String, dynamic>>> getMine() async {
    final rows = await Fb.where('course_requests', 'teacher_id', await Fb.myId());
    return _join(rows);
  }

  Future<List<Map<String, dynamic>>> getAllRequests() async {
    await Fb.requireRole(['admin']);
    return _join(await Fb.all('course_requests'));
  }

  Future<String> updateStatus({
    required int requestId,
    required String status,
  }) async {
    if (!['approved', 'rejected'].contains(status)) {
      throw Exception('Invalid request status.');
    }
    await Fb.requireRole(['admin']);
    final req = await Fb.getById('course_requests', requestId);
    if (req == null) throw Exception('Request not found.');
    if (req['status'] != 'pending') {
      throw Exception('This request has already been reviewed.');
    }

    int? courseId;
    if (status == 'approved') {
      final course = await Fb.insert('courses', {
        'teacher_id': req['teacher_id'],
        'title': req['title'],
        'description': req['description'] ?? '',
        'level': req['level'] ?? 'Beginner',
        'status': 'published',
      });
      courseId = Fb.toInt(course['id']);
    }
    await Fb.update('course_requests', requestId, {
      'status': status,
      'course_id': courseId,
      'reviewed_by': await Fb.myId(),
      'reviewed_at': Fb.nowIso(),
    });
    await Fb.notify(
      Fb.toInt(req['teacher_id']),
      'Course request $status',
      'Your request for "${req['title']}" was $status.',
    );
    await Fb.log('course_request_$status', 'Course request "${req['title']}" $status');
    return status == 'approved'
        ? 'Request approved and course created.'
        : 'Request rejected.';
  }
}

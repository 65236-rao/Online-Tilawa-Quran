import '../firebase/fb.dart';
import 'api_enrollment_service.dart';

class ApiAdminEnrollmentService {
  ApiAdminEnrollmentService._();

  static final ApiAdminEnrollmentService instance =
      ApiAdminEnrollmentService._();

  Future<List<Map<String, dynamic>>> getAllEnrollments() async {
    await Fb.requireRole(['admin', 'teacher']);
    if (await Fb.myRole() == 'teacher') {
      return ApiEnrollmentService.instance.getEnrollmentsForTeacher();
    }
    return joinEnrollments(await Fb.all('enrollments'));
  }

  Future<String> updateStatus({
    required int enrollmentId,
    required String status,
  }) async {
    if (!['approved', 'rejected'].contains(status)) {
      throw Exception('Invalid enrollment status.');
    }
    await Fb.requireRole(['admin', 'teacher']);
    final e = await Fb.getById('enrollments', enrollmentId);
    if (e == null) throw Exception('Enrollment not found.');
    await Fb.update('enrollments', enrollmentId, {
      'status': status,
      'reviewed_at': Fb.nowIso(),
    });
    final course = await Fb.getById('courses', Fb.toInt(e['course_id']));
    await Fb.notify(
      Fb.toInt(e['student_id']),
      'Enrollment $status',
      'Your request to join "${course?['title'] ?? 'the course'}" was $status.',
    );
    await Fb.log('enrollment_$status',
        'Enrollment #$enrollmentId for "${course?['title'] ?? ''}" $status');
    return 'Enrollment $status successfully.';
  }
}

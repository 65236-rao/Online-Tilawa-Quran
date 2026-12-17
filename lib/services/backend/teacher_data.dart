import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'backend.dart';
import 'course_mapper.dart';

/// Loads the signed-in teacher's assigned data from Firestore.
class TeacherData {
  TeacherData._();

  static const List<Color> _tints = [
    Color(0xFFE5EEDF),
    Color(0xFFF3E7C9),
    Color(0xFFE8DDEC),
    Color(0xFFDCE7F0),
    Color(0xFFE8D9C6),
  ];
  static Color tint(int i) => _tints[i % _tints.length];

  static bool get live => backendReady && Backend.instance.uid != null;

  static void _requireLive() {
    if (!live) {
      throw StateError('Sign in with an active teacher account to load this data.');
    }
  }

  static String _date(dynamic v) {
    if (v is! Timestamp) return '';
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final d = v.toDate();
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  static Future<List<Map<String, dynamic>>> _myCourseRows() async {
    _requireLive();
    return Backend.instance.courses.watchMine().first;
  }

  static Future<List<Map<String, dynamic>>> _enrollments(String id) async {
    return Backend.instance.enrollments.forCourse(id);
  }

  static Future<int> _lessonCount(String id) async {
    return (await Backend.instance.courses.lessons(id)).length;
  }

  /// Teacher > My Courses
  static Future<List<Map<String, dynamic>>> courses() async {
    final rows = await _myCourseRows();
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < rows.length; i++) {
      final c = rows[i];
      final id = c['id'] as String;
      final enr = await _enrollments(id);
      final total = await _lessonCount(id);
      final progress = enr.isEmpty
          ? 0.0
          : enr
                    .map((e) => (e['progress'] as num?)?.toDouble() ?? 0.0)
                    .reduce((a, b) => a + b) /
                enr.length;
      final category = (c['category'] ?? 'Quran Reading').toString();
      out.add({
        'id': id,
        'title': (c['title'] ?? '').toString(),
        'category': category,
        'students': enr.length,
        'progress': progress.clamp(0.0, 1.0),
        'lessons': total == 0
            ? 'No lessons yet'
            : '${(progress * total).round()} of $total lessons',
        'icon': iconForCategory(category),
        'color': tint(i),
        'description': (c['description'] ?? '').toString(),
      });
    }
    return out;
  }

  /// Teacher > Students (everyone enrolled in one of my courses)
  static Future<List<Map<String, dynamic>>> students() async {
    final rows = await _myCourseRows();
    final names = <String, String>{};
    final out = <Map<String, dynamic>>[];
    for (final c in rows) {
      final id = c['id'] as String;
      final total = await _lessonCount(id);
      for (final e in await _enrollments(id)) {
        final sid = (e['studentId'] ?? '').toString();
        if (sid.isEmpty) continue;
        names[sid] = (e['studentName'] ?? 'Student').toString();
        final done = (e['lessonsCompleted'] as num?)?.toInt() ?? 0;
        out.add({
          'id': sid,
          'courseId': id,
          'name': names[sid],
          'course': (c['title'] ?? '').toString(),
          'progress': ((e['progress'] as num?)?.toDouble() ?? 0.0).clamp(
            0.0,
            1.0,
          ),
          'lessons': total == 0
              ? '$done lessons done'
              : '$done of $total lessons',
          'color': tint(out.length),
        });
      }
    }
    return out;
  }

  /// Teacher > Assignments
  static Future<List<Map<String, dynamic>>> assignments() async {
    _requireLive();
    final rows = await Backend.instance.assignments.watchMine().first;
    final courseRows = await _myCourseRows();
    final titles = {
      for (final c in courseRows)
        c['id'] as String: (c['title'] ?? '').toString(),
    };
    final out = <Map<String, dynamic>>[];
    for (final a in rows) {
      final cid = (a['courseId'] ?? '').toString();
      out.add({
        'id': a['id'],
        'title': (a['title'] ?? '').toString(),
        'course': titles[cid] ?? '',
        'dueDate': _date(a['dueDate']),
        'students': cid.isEmpty ? 0 : (await _enrollments(cid)).length,
        'status': a['status']?.toString(),
        'icon': Icons.assignment_rounded,
      });
    }
    return out;
  }

  static String timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return _date(Timestamp.fromDate(d));
  }

  /// Everything the Teacher Dashboard and Teacher Profile need.
  static Future<Map<String, dynamic>> overview() async {
    final out = <String, dynamic>{
      'name': '',
      'students': 0,
      'courses': 0,
      'pending': 0,
      'quizzes': 0,
      'classes': <Map<String, String>>[],
      'activities': <Map<String, String>>[],
      'subjects': <String>[],
    };
    _requireLive();
    final me = await Backend.instance.users.get(Backend.instance.uid!);
      out['name'] = (me?['name'] ?? '').toString();
      final rows = await _myCourseRows();
      var students = 0;
      final classes = <Map<String, String>>[];
      final recent = <Map<String, dynamic>>[];
      final subjects = <String>{};
      for (final c in rows) {
        final enr = await _enrollments(c['id'] as String);
        students += enr.length;
        subjects.add((c['category'] ?? 'Quran Reading').toString());
        final bits = [
          (c['level'] ?? '').toString(),
          (c['duration'] ?? '').toString(),
        ].where((e) => e.isNotEmpty).join(' • ');
        classes.add({
          'title': (c['title'] ?? '').toString(),
          'time': bits.isEmpty ? 'Self-paced' : bits,
          'students': '${enr.length} students',
          'icon': 'book',
        });
        for (final e in enr) {
          recent.add({...e, 'courseTitle': (c['title'] ?? '').toString()});
        }
      }
      recent.sort((a, b) {
        final x = a['enrolledAt'], y = b['enrolledAt'];
        if (x is Timestamp && y is Timestamp) return y.compareTo(x);
        return 0;
      });
      final activities = <Map<String, String>>[];
      for (final e in recent.take(5)) {
        final name = (e['studentName'] ?? 'A student').toString();
        final t = e['enrolledAt'];
        activities.add({
          'title': 'New enrollment',
          'subtitle': '$name joined ${e['courseTitle']}',
          'time': t is Timestamp ? timeAgo(t.toDate()) : '',
          'icon': 'event',
        });
      }
      final asg = await assignments();
      final quizzes = await Backend.instance.quizzes.watchMine().first;
      out['students'] = students;
      out['courses'] = rows.length;
      out['pending'] = asg.where((a) => a['status'] == 'Pending').length;
      out['quizzes'] = quizzes.length;
      out['classes'] = classes;
      out['activities'] = activities;
      out['subjects'] = subjects.toList();
    return out;
  }
}

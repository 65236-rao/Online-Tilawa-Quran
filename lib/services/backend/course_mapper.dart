import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../widgets/course_card.dart';
import 'backend.dart';

/// True when Firebase started correctly (otherwise screens use sample data).
bool get backendReady => Firebase.apps.isNotEmpty;

IconData iconForCategory(String category) {
  switch (category.toLowerCase()) {
    case 'tajweed':
      return Icons.record_voice_over_rounded;
    case 'memorization':
      return Icons.auto_stories_rounded;
    case 'arabic':
      return Icons.translate_rounded;
    default:
      return Icons.menu_book_rounded;
  }
}

/// Firestore document -> Course (lessons are loaded when a course is opened).
Course courseFromMap(Map<String, dynamic> m) {
  final category = (m['category'] ?? 'Quran Reading').toString();
  return Course(
    id: m['id'] as String?,
    title: (m['title'] ?? '').toString(),
    instructor: (m['instructorName'] ?? '').toString(),
    level: (m['level'] ?? 'Beginner').toString(),
    duration: (m['duration'] ?? '').toString(),
    category: category,
    description: (m['description'] ?? '').toString(),
    instructorBio: (m['instructorBio'] ?? '').toString(),
    students: (m['studentCount'] as num?)?.toInt() ?? 0,
    icon: iconForCategory(category),
    lessons: const [],
  );
}

/// Loads the lessons of a live course; sample courses are returned unchanged.
Future<Course> courseWithLessons(Course c) async {
  if (c.id == null || !backendReady) return c;
  try {
    final rows = await Backend.instance.courses.lessons(c.id!);
    return Course(
      id: c.id,
      title: c.title,
      instructor: c.instructor,
      level: c.level,
      duration: c.duration,
      category: c.category,
      description: c.description,
      instructorBio: c.instructorBio,
      students: c.students,
      icon: c.icon,
      lessons: rows
          .map(
            (l) => CourseLesson(
              title: (l['title'] ?? '').toString(),
              duration: (l['duration'] ?? '').toString(),
              isPreview: l['isPreview'] == true,
            ),
          )
          .toList(),
    );
  } catch (_) {
    return c;
  }
}

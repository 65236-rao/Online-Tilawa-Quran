import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../widgets/course_card.dart';
import 'backend.dart';

/// Checks whether Firebase is initialized.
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

/// Converts a MySQL course or Firestore course map into a Course.
Course courseFromMap(Map<String, dynamic> m) {
  final title = (m['title'] ?? '').toString();
  final level = (m['level'] ?? 'Beginner').toString();

  final inferredCategory = title.toLowerCase().contains('tajweed')
      ? 'Tajweed'
      : title.toLowerCase().contains('memorization')
      ? 'Memorization'
      : title.toLowerCase().contains('translation')
      ? 'Arabic'
      : 'Quran Reading';
  final category = (m['category'] ?? inferredCategory).toString();

  return Course(
    id: m['id']?.toString(),
    title: title,
    instructor: (m['instructorName'] ?? 'Tilawa Academy').toString(),
    level: level,
    duration: (m['duration'] ?? 'Self-paced').toString(),
    category: category,
    description: (m['description'] ?? '').toString(),
    objectives: (m['objectives'] ?? '').toString(),
    imageUrl: (m['imageUrl'] ?? '').toString(),
    instructorBio: (m['instructorBio'] ?? '').toString(),
    students: (m['studentCount'] as num?)?.toInt() ?? 0,
    icon: iconForCategory(category),
    lessons: const [],
  );
}

/// Loads lessons from Firestore when available.
Future<Course> courseWithLessons(Course c) async {
  if (c.id == null || !backendReady) return c;

  try {
    final rows = await Backend.instance.courses.publishedLessons(c.id!);

    return Course(
      id: c.id,
      title: c.title,
      instructor: c.instructor,
      level: c.level,
      duration: c.duration,
      category: c.category,
      description: c.description,
      objectives: c.objectives,
      imageUrl: c.imageUrl,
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

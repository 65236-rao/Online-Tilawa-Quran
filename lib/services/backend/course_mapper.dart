import 'package:flutter/material.dart';

import '../api/api_lesson_service.dart';
import '../../widgets/course_card.dart';

/// Backend is always ready when using the REST API.
bool get backendReady => true;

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
    instructor: (m['teacher_name'] ?? m['instructorName'] ?? 'Tilawa Academy').toString(),
    level: level,
    duration: (m['duration'] ?? 'Self-paced').toString(),
    category: category,
    description: (m['description'] ?? '').toString(),
    objectives: (m['objectives'] ?? '').toString(),
    imageUrl: (m['imageUrl'] ?? '').toString(),
    instructorBio: (m['instructorBio'] ?? '').toString(),
    // API doesn't return studentCount; use 0 as safe default
    students: 0,
    icon: iconForCategory(category),
    lessons: const [],
  );
}

Future<Course> courseWithLessons(Course c) async {
  if (c.id == null) return c;

  try {
    final courseId = int.tryParse(c.id!) ?? 0;
    if (courseId == 0) return c;

    final rows = await ApiLessonService.instance.getLessons(courseId);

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
              duration: '',
              isPreview: false,
            ),
          )
          .toList(),
    );
  } catch (_) {
    return c;
  }
}

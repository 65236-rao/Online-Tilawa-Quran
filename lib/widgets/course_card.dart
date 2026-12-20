import 'package:flutter/material.dart';

import 'section_title.dart';

class CourseLesson {
  final String title;
  final String duration;
  final bool isPreview;

  const CourseLesson({
    required this.title,
    required this.duration,
    this.isPreview = false,
  });
}

class Course {
  final String? id;
  final String title;
  final String instructor;
  final String level;
  final String duration;
  final String category;
  final String description;
  final String objectives;
  final String imageUrl;
  final String instructorBio;
  final int students;
  final IconData icon;
  final List<CourseLesson> lessons;

  const Course({
    this.id,
    required this.title,
    required this.instructor,
    required this.level,
    required this.duration,
    required this.category,
    required this.description,
    this.objectives = '',
    this.imageUrl = '',
    required this.instructorBio,
    required this.students,
    required this.icon,
    required this.lessons,
  });

  int get lessonCount => lessons.length;
}

class CourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onTap;

  const CourseCard({super.key, required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final level = course.level.trim();
    final sub = [
      if (course.instructor.isNotEmpty) course.instructor,
      if (course.lessonCount > 0) '${course.lessonCount} lessons',
      if (course.lessonCount == 0 && course.category.isNotEmpty)
        course.category,
    ].join(' • ');
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE2E6E0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: appEmerald,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFFE7D7B5),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: appInk,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: appMuted, fontSize: 11),
                      ),
                    ],
                    if (level.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCE8DF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${level[0].toUpperCase()}${level.substring(1)}',
                          style: const TextStyle(
                            color: appEmerald,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: appMuted),
            ],
          ),
        ),
      ),
    );
  }
}

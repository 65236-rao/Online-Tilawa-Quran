import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../theme/app_theme.dart';
import '../lessons/lesson_editor_dialog.dart';
import 'admin_public_lessons_screen.dart';

class AdminCoursesScreen extends StatelessWidget {
  const AdminCoursesScreen({super.key});

  Future<void> _editCourse(
    BuildContext context, {
    Map<String, dynamic>? course,
  }) async {
    try {
      final teachers = await Backend.instance.users.activeTeachers();
      if (!context.mounted) return;
      final data = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _CourseEditor(course: course, teachers: teachers),
      );
      if (data == null) return;
      if (course == null) {
        await Backend.instance.courses.create(data);
      } else {
        await Backend.instance.courses.update(course['id'] as String, data);
      }
    } catch (error) {
      if (context.mounted) _message(context, 'Could not save course: $error');
    }
  }

  Future<void> _deleteCourse(
    BuildContext context,
    Map<String, dynamic> course,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete course?'),
        content: const Text('This also removes its lessons.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await Backend.instance.courses.deleteWithLessons(course['id'] as String);
    } catch (error) {
      if (context.mounted) _message(context, 'Could not delete course: $error');
    }
  }

  static void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Course Management'),
        actions: [
          IconButton(
            tooltip: 'Manage free introductory lessons',
            icon: const Icon(Icons.public),
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminPublicLessonsScreen(),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editCourse(context),
        icon: const Icon(Icons.add),
        label: const Text('Add course'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Backend.instance.courses.watchAll(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load courses: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final courses = snapshot.data!;
          if (courses.isEmpty) {
            return const Center(child: Text('No courses have been created.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: courses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final course = courses[index];
              final published = course['published'] == true;
              return Card(
                child: ListTile(
                  title: Text(
                    (course['title'] ?? 'Untitled course').toString(),
                  ),
                  subtitle: Text(
                    '${course['category'] ?? 'Uncategorized'} • '
                    '${published ? 'Published' : 'Draft'} • '
                    'Assigned: ${course['teacherId'] ?? 'Unassigned'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  leading: Icon(
                    published ? Icons.public : Icons.visibility_off_outlined,
                    color: published ? AppColors.emerald : Colors.orange,
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'lessons') {
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminCourseLessonsScreen(
                              courseId: course['id'] as String,
                              courseTitle: (course['title'] ?? '').toString(),
                            ),
                          ),
                        );
                      } else if (action == 'edit') {
                        _editCourse(context, course: course);
                      } else if (action == 'delete') {
                        _deleteCourse(context, course);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'lessons',
                        child: Text('Review lessons'),
                      ),
                      PopupMenuItem(value: 'edit', child: Text('Edit course')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete course'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CourseEditor extends StatefulWidget {
  const _CourseEditor({this.course, required this.teachers});

  final Map<String, dynamic>? course;
  final List<Map<String, dynamic>> teachers;

  @override
  State<_CourseEditor> createState() => _CourseEditorState();
}

class _CourseEditorState extends State<_CourseEditor> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _objectives;
  late final TextEditingController _imageUrl;
  late final TextEditingController _order;
  late String _category;
  late String? _teacherId;
  late bool _published;

  static const _categories = [
    'Quran Reading',
    'Tajweed',
    'Quran Understanding',
    'Memorization',
    'Arabic',
  ];

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _title = TextEditingController(text: (course?['title'] ?? '').toString());
    _description = TextEditingController(
      text: (course?['description'] ?? '').toString(),
    );
    _objectives = TextEditingController(
      text: (course?['objectives'] ?? '').toString(),
    );
    _imageUrl = TextEditingController(
      text: (course?['imageUrl'] ?? '').toString(),
    );
    _order = TextEditingController(
      text: ((course?['order'] as num?)?.toInt() ?? 1).toString(),
    );
    final category = (course?['category'] ?? _categories.first).toString();
    _category = _categories.contains(category) ? category : _categories.first;
    _teacherId = course?['teacherId'] as String?;
    _published = course?['published'] == true;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _objectives.dispose();
    _imageUrl.dispose();
    _order.dispose();
    super.dispose();
  }

  void _save() {
    final order = int.tryParse(_order.text.trim());
    if (_title.text.trim().isEmpty ||
        _description.text.trim().isEmpty ||
        order == null ||
        order < 0) {
      return;
    }
    var instructorName = 'Tilawa Academy';
    if (_teacherId != null) {
      instructorName = 'Assigned teacher';
      for (final teacher in widget.teachers) {
        if (teacher['id'] == _teacherId) {
          instructorName = (teacher['name'] ?? teacher['email'] ?? '')
              .toString();
          break;
        }
      }
    }
    Navigator.pop(context, {
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'objectives': _objectives.text.trim(),
      'imageUrl': _imageUrl.text.trim(),
      'category': _category,
      'published': _published,
      'order': order,
      'teacherId': _teacherId,
      'instructorName': instructorName,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.course == null ? 'Add course' : 'Edit course'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              TextField(
                controller: _objectives,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Learning objectives',
                ),
              ),
              TextField(
                controller: _imageUrl,
                decoration: const InputDecoration(labelText: 'Image URL'),
                keyboardType: TextInputType.url,
              ),
              TextField(
                controller: _order,
                decoration: const InputDecoration(labelText: 'Display order'),
                keyboardType: TextInputType.number,
              ),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              DropdownButtonFormField<String?>(
                initialValue: _teacherId,
                decoration: const InputDecoration(
                  labelText: 'Assigned active teacher',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Unassigned'),
                  ),
                  if (_teacherId != null &&
                      !widget.teachers.any(
                        (teacher) => teacher['id'] == _teacherId,
                      ))
                    DropdownMenuItem<String?>(
                      value: _teacherId,
                      child: const Text('Inactive or unavailable teacher'),
                    ),
                  ...widget.teachers.map((teacher) {
                    final id = teacher['id'] as String;
                    final name = (teacher['name'] ?? teacher['email'] ?? id)
                        .toString();
                    return DropdownMenuItem<String?>(
                      value: id,
                      child: Text(name, overflow: TextOverflow.ellipsis),
                    );
                  }),
                ],
                onChanged: (value) => setState(() => _teacherId = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Published course'),
                value: _published,
                onChanged: (value) => setState(() => _published = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

class AdminCourseLessonsScreen extends StatelessWidget {
  const AdminCourseLessonsScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  final String courseId;
  final String courseTitle;

  Future<void> _editLesson(
    BuildContext context, {
    Map<String, dynamic>? lesson,
  }) async {
    final currentLessons = await Backend.instance.courses.lessons(courseId);
    if (!context.mounted) return;
    final edited = await showLessonEditorDialog(
      context,
      lesson: lesson,
      nextOrder: currentLessons.length + 1,
    );
    if (edited == null) return;
    try {
      if (lesson == null) {
        await Backend.instance.courses.addLesson(courseId, {
          ...edited,
          'published': false,
          'teacherId': null,
          'reviewStatus': 'approved',
        });
      } else {
        await Backend.instance.courses.updateLesson(
          courseId,
          lesson['id'] as String,
          edited,
        );
      }
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not save lesson: $error');
      }
    }
  }

  Future<void> _setLessonState(
    BuildContext context,
    Map<String, dynamic> lesson, {
    String? reviewStatus,
    bool? published,
    String? feedback,
  }) async {
    try {
      final changes = <String, dynamic>{};
      if (reviewStatus != null) {
        changes['reviewStatus'] = reviewStatus;
      }
      if (published != null) {
        changes['published'] = published;
      }
      if (feedback != null) {
        changes['reviewFeedback'] = feedback;
      }
      await Backend.instance.courses.updateLesson(
        courseId,
        lesson['id'] as String,
        changes,
      );
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not update lesson: $error');
      }
    }
  }

  Future<void> _rejectLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final feedback = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject lesson submission'),
        content: TextField(
          controller: feedback,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Feedback for the teacher',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, feedback.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    feedback.dispose();
    if (value == null) return;
    if (!context.mounted) return;
    await _setLessonState(
      context,
      lesson,
      reviewStatus: 'rejected',
      published: false,
      feedback: value,
    );
  }

  Future<void> _deleteLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete lesson?'),
        content: Text('Delete "${lesson['title']}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await Backend.instance.courses.deleteLesson(
        courseId,
        lesson['id'] as String,
      );
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not delete lesson: $error');
      }
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Lessons · $courseTitle')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editLesson(context),
        icon: const Icon(Icons.add),
        label: const Text('Add lesson'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Backend.instance.courses.watchLessons(courseId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load lessons: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final lessons = snapshot.data!;
          if (lessons.isEmpty) {
            return const Center(child: Text('No lessons in this course yet.'));
          }
          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: lessons.length,
            onReorderItem: (oldIndex, newIndex) async {
              final reordered = List<Map<String, dynamic>>.of(lessons);
              final lesson = reordered.removeAt(oldIndex);
              reordered.insert(newIndex, lesson);
              try {
                await Backend.instance.courses.reorderLessons(
                  courseId,
                  reordered,
                );
              } catch (error) {
                if (context.mounted) {
                  _showMessage(context, 'Could not reorder lessons: $error');
                }
              }
            },
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              final status = (lesson['reviewStatus'] ?? 'draft').toString();
              final published = lesson['published'] == true;
              return Card(
                key: ValueKey(lesson['id']),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${index + 1}')),
                  title: Text((lesson['title'] ?? '').toString()),
                  subtitle: Text(
                    'Review: ${status.toUpperCase()}'
                    '${published ? ' • PUBLISHED' : ''}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') {
                        _editLesson(context, lesson: lesson);
                      } else if (action == 'approve') {
                        _setLessonState(
                          context,
                          lesson,
                          reviewStatus: 'approved',
                        );
                      } else if (action == 'reject') {
                        _rejectLesson(context, lesson);
                      } else if (action == 'publish') {
                        _setLessonState(
                          context,
                          lesson,
                          reviewStatus: 'published',
                          published: true,
                        );
                      } else if (action == 'unpublish') {
                        _setLessonState(
                          context,
                          lesson,
                          reviewStatus: 'approved',
                          published: false,
                        );
                      } else if (action == 'delete') {
                        _deleteLesson(context, lesson);
                      }
                    },
                    itemBuilder: (_) {
                      final items = <PopupMenuEntry<String>>[
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      ];
                      if (status == 'pending' || status == 'rejected') {
                        items.add(
                          const PopupMenuItem(
                            value: 'approve',
                            child: Text('Approve submission'),
                          ),
                        );
                      }
                      if (status == 'pending') {
                        items.add(
                          const PopupMenuItem(
                            value: 'reject',
                            child: Text('Reject submission'),
                          ),
                        );
                      }
                      if (status == 'approved' && !published) {
                        items.add(
                          const PopupMenuItem(
                            value: 'publish',
                            child: Text('Publish'),
                          ),
                        );
                      }
                      if (published) {
                        items.add(
                          const PopupMenuItem(
                            value: 'unpublish',
                            child: Text('Unpublish'),
                          ),
                        );
                      }
                      items.add(
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete'),
                        ),
                      );
                      return items;
                    },
                  ),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text((lesson['title'] ?? '').toString()),
                      content: SingleChildScrollView(
                        child: Text((lesson['content'] ?? '').toString()),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

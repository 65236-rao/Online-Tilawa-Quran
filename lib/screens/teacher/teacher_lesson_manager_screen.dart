import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../lessons/lesson_editor_dialog.dart';

class TeacherLessonManagerScreen extends StatelessWidget {
  const TeacherLessonManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assigned Courses')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Backend.instance.courses.watchMine(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load assigned courses: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final courses = snapshot.data!;
          if (courses.isEmpty) {
            return const Center(
              child: Text('No courses have been assigned to your account.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: courses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final course = courses[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text((course['title'] ?? 'Course').toString()),
                  subtitle: Text(
                    (course['description'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TeacherCourseLessonsScreen(
                        courseId: course['id'] as String,
                        courseTitle: (course['title'] ?? '').toString(),
                      ),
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

class TeacherCourseLessonsScreen extends StatelessWidget {
  const TeacherCourseLessonsScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  final String courseId;
  final String courseTitle;

  Future<void> _addLesson(BuildContext context) async {
    final lessons = await Backend.instance.courses.lessons(courseId);
    if (!context.mounted) return;
    final data = await showLessonEditorDialog(
      context,
      nextOrder: lessons.length + 1,
    );
    if (data == null) return;
    try {
      await Backend.instance.courses.addLesson(courseId, {
        ...data,
        'teacherId': Backend.instance.uid,
        'published': false,
        'reviewStatus': 'draft',
      });
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not save draft: $error');
      }
    }
  }

  Future<void> _editLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final lessons = await Backend.instance.courses.lessons(courseId);
    if (!context.mounted) return;
    final data = await showLessonEditorDialog(
      context,
      lesson: lesson,
      nextOrder: lessons.length + 1,
    );
    if (data == null) return;
    try {
      await Backend.instance.courses.updateLesson(
        courseId,
        lesson['id'] as String,
        {...data, 'reviewStatus': 'draft'},
      );
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not save draft: $error');
      }
    }
  }

  Future<void> _submitLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit lesson for review?'),
        content: const Text(
          'You will not be able to edit it until an admin reviews it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep draft'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await Backend.instance.courses.submitLesson(
        courseId,
        lesson['id'] as String,
      );
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not submit lesson: $error');
      }
    }
  }

  Future<void> _moveLesson(
    BuildContext context,
    List<Map<String, dynamic>> lessons,
    int index,
    int direction,
  ) async {
    final editable = lessons
        .where(
          (item) =>
              item['teacherId'] == Backend.instance.uid &&
              item['published'] != true &&
              ['draft', 'rejected'].contains(item['reviewStatus']),
        )
        .toList();
    final current = lessons[index];
    final editableIndex = editable.indexWhere(
      (item) => item['id'] == current['id'],
    );
    final targetIndex = editableIndex + direction;
    if (editableIndex < 0 ||
        targetIndex < 0 ||
        targetIndex >= editable.length) {
      return;
    }

    final first = editable[editableIndex];
    final second = editable[targetIndex];
    final firstOrder = (first['order'] as num?)?.toInt() ?? editableIndex + 1;
    final secondOrder = (second['order'] as num?)?.toInt() ?? targetIndex + 1;
    try {
      await Future.wait([
        Backend.instance.courses.updateLesson(courseId, first['id'] as String, {
          'order': secondOrder,
        }),
        Backend.instance.courses.updateLesson(
          courseId,
          second['id'] as String,
          {'order': firstOrder},
        ),
      ]);
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Could not reorder drafts: $error');
      }
    }
  }

  Future<void> _deleteLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete draft?'),
        content: const Text('Only your unpublished draft can be deleted.'),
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
    final uid = Backend.instance.uid;
    return Scaffold(
      appBar: AppBar(title: Text('Lessons · $courseTitle')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addLesson(context),
        icon: const Icon(Icons.add),
        label: const Text('New draft'),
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
            return const Center(
              child: Text('No lessons yet. Add a lesson draft to begin.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: lessons.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              final status = (lesson['reviewStatus'] ?? 'draft').toString();
              final isOwner = lesson['teacherId'] == uid;
              final canEdit =
                  isOwner &&
                  lesson['published'] != true &&
                  (status == 'draft' || status == 'rejected');
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${index + 1}')),
                  title: Text((lesson['title'] ?? '').toString()),
                  subtitle: Text(
                    'Status: ${status.toUpperCase()}'
                    '${status == 'rejected' ? ' — ${lesson['reviewFeedback'] ?? 'revise and resubmit'}' : ''}',
                    maxLines: 2,
                  ),
                  trailing: canEdit
                      ? PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _editLesson(context, lesson);
                            } else if (action == 'submit') {
                              _submitLesson(context, lesson);
                            } else if (action == 'delete') {
                              _deleteLesson(context, lesson);
                            } else if (action == 'moveUp') {
                              _moveLesson(context, lessons, index, -1);
                            } else if (action == 'moveDown') {
                              _moveLesson(context, lessons, index, 1);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit draft'),
                            ),
                            const PopupMenuItem(
                              value: 'submit',
                              child: Text('Submit for review'),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete draft'),
                            ),
                            if (index > 0)
                              const PopupMenuItem(
                                value: 'moveUp',
                                child: Text('Move earlier'),
                              ),
                            if (index < lessons.length - 1)
                              const PopupMenuItem(
                                value: 'moveDown',
                                child: Text('Move later'),
                              ),
                          ],
                        )
                      : const Icon(Icons.lock_outline),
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

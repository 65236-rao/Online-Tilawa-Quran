import 'package:flutter/material.dart';

import '../../services/api/api_admin_user_service.dart';
import '../../services/api/api_admin_enrollment_service.dart';
import '../../services/api/api_courses_service.dart';
import '../../services/api/api_lesson_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../theme/app_theme.dart';

class AdminCoursesScreen extends StatefulWidget {
  const AdminCoursesScreen({super.key});

  @override
  State<AdminCoursesScreen> createState() => _AdminCoursesScreenState();
}

class _AdminCoursesScreenState extends State<AdminCoursesScreen> {
  int _refreshKey = 0;

  Future<void> _editCourse(
    BuildContext context, {
    Map<String, dynamic>? course,
  }) async {
    final teachers = <Map<String, dynamic>>[];
    try {
      final allUsers = await ApiAdminUserService.instance.getAllUsers();
      teachers.addAll(allUsers
          .where((u) =>
              (u['role'] ?? '').toString() == 'teacher' &&
              (u['status'] ?? '').toString() == 'active')
          .toList());
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load teachers: $error')),
        );
      }
      return;
    }

    if (!context.mounted) return;

    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CourseEditor(course: course, teachers: teachers),
    );
    if (data == null) return;

    try {
      if (course == null) {
        await ApiTeacherCourseService.instance.create(
          title: data['title'] as String,
          description: data['description'] as String,
          level: data['level'] as String,
          teacherId: data['teacher_id'] as int?,
        );
      } else {
        final id = course['id'] as int;
        await ApiTeacherCourseService.instance.update(
          id: id,
          title: data['title'] as String,
          description: data['description'] as String,
          level: data['level'] as String,
          status: data['status'] as String,
          teacherId: data['teacher_id'] as int?,
        );
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Course saved.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save course: $error')));
      }
    }
  }

  Future<void> _deleteCourse(BuildContext context, Map<String, dynamic> course) async {
    final id = course['id'] as int;

    int enrollmentCount = 0;
    try {
      final all = await ApiAdminEnrollmentService.instance.getAllEnrollments();
      if (!context.mounted) return;
      enrollmentCount = all.where((e) => (e['course_id'] as num?)?.toInt() == id).length;
    } catch (_) {}

    if (!context.mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete course?'),
        content: Text(
          enrollmentCount > 0
              ? 'This will also remove $enrollmentCount enrollment(s) and all lessons.'
              : 'This also removes its lessons.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await ApiCoursesService.instance.deleteCourse(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Course deleted.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete course: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: const Text(
          'Course Management',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editCourse(context),
        icon: const Icon(Icons.add),
        label: const Text('Add course'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        key: ValueKey(_refreshKey),
        future: ApiTeacherCourseService.instance.getMine(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 45, color: Colors.red),
                    const SizedBox(height: 12),
                    Text('Could not load courses: ${snapshot.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() => _refreshKey++),
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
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
              final id = (course['id'] as num).toInt();
              final published = (course['status'] ?? '').toString() == 'published';
              return Card(
                child: ListTile(
                  title: Text(
                    (course['title'] ?? 'Untitled course').toString(),
                  ),
                  subtitle: Text(
                    '${course['level'] ?? 'Uncategorized'} • '
                    '${published ? 'Published' : 'Draft'} • '
                    'Teacher: ${course['teacher_name'] ?? course['teacher_id'] ?? 'Unassigned'}',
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
                              courseId: id,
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
  late final TextEditingController _levelController;
  late String _status;
  int? _teacherId;
  late final List<Map<String, dynamic>> _teachers;

  static const _levels = ['Beginner', 'Intermediate', 'Advanced'];
  static const _statuses = ['draft', 'published', 'archived'];

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _title = TextEditingController(text: (course?['title'] ?? '').toString());
    _description = TextEditingController(
      text: (course?['description'] ?? '').toString(),
    );
    final level = (course?['level'] ?? _levels.first).toString();
    _levelController = TextEditingController(
      text: _levels.contains(level) ? level : _levels.first,
    );
    _status = (course?['status'] ?? 'draft').toString();
    if (!_statuses.contains(_status)) _status = 'draft';
    _teacherId = (course?['teacher_id'] as num?)?.toInt();
    _teachers = [...widget.teachers];
    final currentId = (course?['teacher_id'] as num?)?.toInt();
    if (currentId != null) {
      final current = widget.teachers.firstWhere(
        (t) => (t['id'] as num?)?.toInt() == currentId,
        orElse: () => <String, dynamic>{
          'id': currentId,
          'full_name': 'Unassigned (Inactive or not found)',
          'status': 'inactive',
        },
      );
      _teachers.add(current);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _levelController.dispose();
    super.dispose();
  }

  void _save() {
    if (_title.text.trim().isEmpty || _description.text.trim().isEmpty) {
      return;
    }
    Navigator.pop(context, {
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'level': _levelController.text.trim(),
      'status': _status,
      'teacher_id': _teacherId,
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
              DropdownButtonFormField<String>(
                initialValue: _levelController.text.trim().isNotEmpty
                    ? _levelController.text
                    : _levels.first,
                decoration: const InputDecoration(labelText: 'Level'),
                items: _levels
                    .map(
                      (level) => DropdownMenuItem(
                        value: level,
                        child: Text(level),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) _levelController.text = value;
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: _statuses
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(status.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _status = value);
                },
              ),
              DropdownButtonFormField<int?>(
                initialValue: _teacherId,
                decoration: const InputDecoration(labelText: 'Assign Teacher'),
                hint: const Text('Unassigned'),
                items: _teachers
                    .map(
                      (t) => DropdownMenuItem<int?>(
                        value: (t['id'] as num).toInt(),
                        child: Text(
                          (t['full_name'] ?? t['name'] ?? 'Teacher #${t['id']}').toString(),
                          style: (t['status'] ?? '').toString() == 'inactive'
                              ? const TextStyle(color: Colors.grey)
                              : null,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _teacherId = value),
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

class AdminCourseLessonsScreen extends StatefulWidget {
  const AdminCourseLessonsScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  final int courseId;
  final String courseTitle;

  @override
  State<AdminCourseLessonsScreen> createState() => _AdminCourseLessonsScreenState();
}

class _AdminCourseLessonsScreenState extends State<AdminCourseLessonsScreen> {
  List<Map<String, dynamic>> lessons = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadLessons();
  }

  Future<void> loadLessons() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final all = await ApiLessonService.instance.getLessons(widget.courseId);
      if (!mounted) return;
      setState(() {
        lessons = all;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _editLesson({Map<String, dynamic>? lesson}) async {
    final currentLessons = lessons;
    final nextOrder = currentLessons.length + 1;
    final edited = await showLessonEditorDialog(
      context,
      lesson: lesson,
      nextOrder: nextOrder,
    );
    if (edited == null) return;
    try {
      if (lesson == null) {
        await ApiLessonService.instance.addLesson(
          courseId: widget.courseId,
          title: edited['title'] as String,
          description: edited['description'] as String?,
          content: edited['content'] as String?,
          lessonOrder: (edited['lesson_order'] as num).toInt(),
        );
      } else {
        final id = lesson['id'] as int;
        await ApiLessonService.instance.updateLesson(
          lessonId: id,
          title: edited['title'] as String,
          description: edited['description'] as String?,
          content: edited['content'] as String?,
          lessonOrder: (edited['lesson_order'] as num).toInt(),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Lesson saved.')));
      await loadLessons();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save lesson: $error')),
      );
    }
  }

  Future<void> _deleteLesson(Map<String, dynamic> lesson) async {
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
      final id = lesson['id'] as int;
      await ApiLessonService.instance.deleteLesson(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Lesson deleted.')));
      await loadLessons();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete lesson: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 45, color: Colors.red),
              const SizedBox(height: 12),
              Text('Could not load lessons: $errorMessage',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: loadLessons,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }
    if (lessons.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.library_add, size: 60, color: Colors.grey),
            const SizedBox(height: 12),
            Text('No lessons in "${widget.courseTitle}" yet.'),
            const SizedBox(height: 8),
            const Text('Add your first lesson to get started.'),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: lessons.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        final title = (lesson['title'] ?? '').toString();
        final content = (lesson['content'] ?? '').toString();
        final order = (lesson['lesson_order'] ?? index + 1).toString();
        return Card(
          key: ValueKey(lesson['id']),
          child: ListTile(
            leading: CircleAvatar(child: Text(order)),
            title: Text(title),
            subtitle: content.isNotEmpty
                ? Text(content, maxLines: 1, overflow: TextOverflow.ellipsis)
                : null,
            trailing: PopupMenuButton<String>(
              onSelected: (action) {
                if (action == 'edit') {
                  _editLesson(lesson: lesson);
                } else if (action == 'delete') {
                  _deleteLesson(lesson);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
            onTap: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(title),
                content: SingleChildScrollView(
                  child: Text(content),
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
  }
}

Future<Map<String, dynamic>?> showLessonEditorDialog(
  BuildContext context, {
  Map<String, dynamic>? lesson,
  required int nextOrder,
}) {
  final title = TextEditingController(
    text: (lesson?['title'] ?? '').toString(),
  );
  final description = TextEditingController(
    text: (lesson?['description'] ?? '').toString(),
  );
  final content = TextEditingController(
    text: (lesson?['content'] ?? '').toString(),
  );
  final order = TextEditingController(
    text: ((lesson?['lesson_order'] as num?)?.toInt() ?? nextOrder).toString(),
  );

  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(lesson == null ? 'Add lesson' : 'Edit lesson'),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: description,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              TextField(
                controller: content,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(labelText: 'Content'),
              ),
              TextField(
                controller: order,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Order'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsedOrder = int.tryParse(order.text.trim());
            if (title.text.trim().isEmpty ||
                description.text.trim().isEmpty ||
                content.text.trim().isEmpty ||
                parsedOrder == null ||
                parsedOrder < 1) {
              return;
            }
            Navigator.pop(dialogContext, {
              'title': title.text.trim(),
              'description': description.text.trim(),
              'content': content.text.trim(),
              'lesson_order': parsedOrder,
            });
          },
          child: const Text('Save'),
        ),
      ],
    ),
  ).then((result) {
    title.dispose();
    description.dispose();
    content.dispose();
    order.dispose();
    return result;
  });
}

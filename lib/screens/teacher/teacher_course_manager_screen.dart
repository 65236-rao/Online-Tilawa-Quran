import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api/api_teacher_course_service.dart';
import '../../services/api/api_course_request_service.dart';
import '../../services/api/api_lesson_service.dart';

class TeacherCourseManagerScreen extends StatefulWidget {
  const TeacherCourseManagerScreen({super.key});

  @override
  State<TeacherCourseManagerScreen> createState() =>
      _TeacherCourseManagerScreenState();
}

class _TeacherCourseManagerScreenState
    extends State<TeacherCourseManagerScreen> {
  List<Map<String, dynamic>> courses = [];
  bool loading = true;
  String? loadError;

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  Future<void> loadCourses() async {
    try {
      setState(() {
        loading = true;
        loadError = null;
      });
      final rows = await ApiTeacherCourseService.instance.getMine();
      if (!mounted) return;
      setState(() {
        courses = rows;
        loading = false;
        loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = e.toString();
      });
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> openForm([Map<String, dynamic>? course]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _CourseFormScreen(course: course)),
    );

    if (changed == true) loadCourses();
  }

  Future<void> openLessons(Map<String, dynamic> course) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _LessonsScreen(course: course)),
    );
    loadCourses();
  }

  Future<void> viewRequests() async {
    if (!mounted) return;
    try {
      final rows = await ApiCourseRequestService.instance.getMine();
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('My Course Requests'),
          content: SizedBox(
            width: 450,
            child: rows.isEmpty
                ? const Text('You have not submitted any course requests.')
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final request = rows[index];
                      final status = (request['status'] ?? 'pending')
                          .toString();

                      final color = status == 'approved'
                          ? Colors.green
                          : status == 'rejected'
                          ? Colors.red
                          : Colors.orange;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          (request['title'] ?? '').toString(),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Level: ${request['level'] ?? 'Beginner'}',
                        ),
                        trailing: Chip(
                          label: Text(status.toUpperCase()),
                          backgroundColor: color.withValues(alpha: 0.15),
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      message('Could not load requests: $e');
    }
  }

  Future<void> changeStatus(Map<String, dynamic> course, String status) async {
    try {
      await ApiTeacherCourseService.instance.update(
        id: course['id'] as int,
        title: (course['title'] ?? '').toString(),
        description: (course['description'] ?? '').toString(),
        level: (course['level'] ?? 'Beginner').toString(),
        status: status,
      );

      message(status == 'published' ? 'Course published.' : 'Course unpublished.');
      loadCourses();
    } catch (e) {
      message('Could not update course: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Manage Courses',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: viewRequests,
            tooltip: 'My Course Requests',
            icon: const Icon(Icons.assignment_outlined),
          ),
          IconButton(
            onPressed: loadCourses,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Create course'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: loadCourses,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : courses.isEmpty
          ? const Center(
              child: Text(
                'No courses assigned to you. Create a course or contact an administrator.',
              ),
            )
          : RefreshIndicator(
              onRefresh: loadCourses,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: courses.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final course = courses[index];
                  final published = course['status'] == 'published';

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(child: Icon(Icons.menu_book)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  (course['title'] ?? '').toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'lessons') {
                                    openLessons(course);
                                  } else if (value == 'publish') {
                                    changeStatus(course, 'published');
                                  } else if (value == 'unpublish') {
                                    changeStatus(course, 'draft');
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'lessons',
                                    child: Text('Manage lessons'),
                                  ),
                                  if (!published)
                                    const PopupMenuItem(
                                      value: 'publish',
                                      child: Text('Publish'),
                                    )
                                  else
                                    const PopupMenuItem(
                                      value: 'unpublish',
                                      child: Text('Unpublish'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${course['level'] ?? 'Beginner'} • '
                            'Course ID: ${course['id']}',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            (course['description'] ?? '').toString(),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Divider(),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              published ? Icons.check_circle : Icons.pending,
                              color: published ? Colors.green : Colors.orange,
                            ),
                            title: Text(
                              published ? 'Published' : 'Not published',
                            ),
                            subtitle: Text(
                              published
                                  ? 'Visible to students'
                                  : 'Course is not visible to students',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

// COURSE REQUEST FORM (now uses API for course creation)

class _CourseFormScreen extends StatefulWidget {
  final Map<String, dynamic>? course;

  const _CourseFormScreen({this.course});

  @override
  State<_CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<_CourseFormScreen> {
  final title = TextEditingController();
  final description = TextEditingController();

  String level = 'Beginner';
  bool saving = false;

  bool get editing => widget.course != null;

  @override
  void initState() {
    super.initState();

    title.text = (widget.course?['title'] ?? '').toString();
    description.text = (widget.course?['description'] ?? '').toString();
    level = (widget.course?['level'] ?? 'Beginner').toString();

    if (!['Beginner', 'Intermediate', 'Advanced'].contains(level)) {
      level = 'Beginner';
    }
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter course title.')));
      return;
    }

    setState(() => saving = true);

    try {
      if (editing) {
        await ApiTeacherCourseService.instance.update(
          id: widget.course!['id'] as int,
          title: title.text.trim(),
          description: description.text.trim(),
          level: level,
          status: (widget.course!['status'] ?? 'draft').toString(),
        );
      } else {
        await ApiTeacherCourseService.instance.create(
          title: title.text.trim(),
          description: description.text.trim(),
          level: level,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(editing ? 'Course updated.' : 'Course created.')));

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(editing ? 'Edit Course' : 'Create Course'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: title,
            decoration: const InputDecoration(
              labelText: 'Course title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: level,
            decoration: const InputDecoration(
              labelText: 'Course level',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'Beginner', child: Text('Beginner')),
              DropdownMenuItem(
                value: 'Intermediate',
                child: Text('Intermediate'),
              ),
              DropdownMenuItem(value: 'Advanced', child: Text('Advanced')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => level = value);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: description,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Course description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: saving ? null : save,
            child: saving
                ? const CircularProgressIndicator()
                : Text(editing ? 'Save course' : 'Create course'),
          ),
        ],
      ),
    );
  }
}

// LESSON MANAGER

class _LessonsScreen extends StatefulWidget {
  final Map<String, dynamic> course;

  const _LessonsScreen({required this.course});

  @override
  State<_LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<_LessonsScreen> {
  List<Map<String, dynamic>> lessons = [];
  bool loading = true;
  String? loadError;

  int get courseId => widget.course['id'] as int;

  @override
  void initState() {
    super.initState();
    loadLessons();
  }

  Future<void> loadLessons() async {
    setState(() => loading = true);

    try {
      final lessonsData = await _loadLessonsFromApi();
      if (!mounted) return;
      setState(() {
        lessons = lessonsData;
        loading = false;
        loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not load lessons: $e')));
    }
  }

  Future<List<Map<String, dynamic>>> _loadLessonsFromApi() async {
    return ApiLessonService.instance.getLessons(courseId);
  }

  void openLesson(Map<String, dynamic> lesson) {
    final title = (lesson['title'] ?? 'Lesson').toString();
    final description = (lesson['description'] ?? '').toString();
    final content = (lesson['content'] ?? '').toString();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _LessonReadingScreen(
          title: title,
          description: description,
          content: content,
        ),
      ),
    );
  }

  Future<void> addLesson() async {
    final lessonTitle = TextEditingController();
    final content = TextEditingController();
    final lessonDescription = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add lesson'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: lessonTitle,
                  decoration: const InputDecoration(labelText: 'Lesson title'),
                ),
                TextField(
                  controller: lessonDescription,
                  decoration: const InputDecoration(
                    labelText: 'Short description',
                  ),
                ),
                TextField(
                  controller: content,
                  minLines: 5,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    labelText: 'Lesson reading material',
                    hintText: 'Write lesson explanation here...',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add lesson'),
          ),
        ],
      ),
    );

    final t = lessonTitle.text.trim();
    final c = content.text.trim();

    lessonTitle.dispose();
    lessonDescription.dispose();
    content.dispose();

    if (ok != true) return;

    if (t.isEmpty || c.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter lesson title and reading material.'),
          ),
        );
      }
      return;
    }

    try {
      await ApiLessonService.instance.addLesson(
        courseId: courseId,
        title: t,
        description: lessonDescription.text.trim(),
        content: c,
        lessonOrder: lessons.length + 1,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Lesson added.')));
      await loadLessons();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not add lesson: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Lessons: ${widget.course['title']}'),
        actions: [
          IconButton(onPressed: loadLessons, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addLesson,
        icon: const Icon(Icons.add),
        label: const Text('Add lesson'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: loadLessons,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : lessons.isEmpty
          ? const Center(child: Text('No lessons found for this course.'))
          : RefreshIndicator(
              onRefresh: loadLessons,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: lessons.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final lesson = lessons[index];

                  return Card(
                    child: ListTile(
                      onTap: () => openLesson(lesson),
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text((lesson['title'] ?? '').toString()),
                      subtitle: Text(
                        (lesson['description'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(
                        Icons.menu_book,
                        color: Color(0xFF176B50),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

// LESSON READING SCREEN

class _LessonReadingScreen extends StatelessWidget {
  final String title;
  final String description;
  final String content;

  const _LessonReadingScreen({
    required this.title,
    required this.description,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6EF),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Lesson Material'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                ],
                const Divider(height: 32),
                const Text(
                  'Reading Material',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF176B50),
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  content.isEmpty
                      ? 'No reading material has been added yet.'
                      : content,
                  style: const TextStyle(fontSize: 16, height: 1.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

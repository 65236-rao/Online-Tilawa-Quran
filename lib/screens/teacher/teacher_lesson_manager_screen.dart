import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api/api_notification_service.dart';
import '../../services/api/api_teacher_course_service.dart';
import '../../services/api/api_lesson_service.dart';
import '../lessons/lesson_editor_dialog.dart';

class TeacherLessonManagerScreen extends StatelessWidget {
  const TeacherLessonManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Assigned Courses'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ApiTeacherCourseService.instance.getMine(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load assigned courses: ${snapshot.error}'),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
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
                        courseId: (course['id'] as int),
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

class TeacherCourseLessonsScreen extends StatefulWidget {
  const TeacherCourseLessonsScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  final int courseId;
  final String courseTitle;

  @override
  State<TeacherCourseLessonsScreen> createState() =>
      _TeacherCourseLessonsScreenState();
}

class _TeacherCourseLessonsScreenState
    extends State<TeacherCourseLessonsScreen> {
  List<Map<String, dynamic>> _lessons = [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadLessons();
  }

  Future<void> _loadLessons() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final lessons = await ApiLessonService.instance.getLessons(widget.courseId);
      if (!mounted) return;
      setState(() {
        _lessons = lessons;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _addLesson(BuildContext context) async {
    final data = await showLessonEditorDialog(
      context,
      nextOrder: _lessons.length + 1,
    );
    if (data == null) return;
    try {
      await ApiLessonService.instance.addLesson(
        courseId: widget.courseId,
        title: data['title'] as String,
        description: data['description'] as String?,
        content: data['content'] as String?,
        lessonOrder: (data['order'] as int? ?? _lessons.length + 1),
      );
      await _loadLessons();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lesson added successfully.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save lesson: $error')));
      }
    }
  }

  Future<void> _editLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final data = await showLessonEditorDialog(
      context,
      lesson: lesson,
      nextOrder: _lessons.length + 1,
    );
    if (data == null) return;
    try {
      await ApiLessonService.instance.updateLesson(
        lessonId: (lesson['id'] as int),
        title: data['title'] as String,
        description: data['description'] as String?,
        content: data['content'] as String?,
        lessonOrder: (data['order'] as int? ?? lesson['lesson_order'] as int? ?? 1),
      );
      await _loadLessons();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lesson updated successfully.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not update lesson: $error')));
      }
    }
  }

  Future<void> _deleteLesson(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete lesson?'),
        content: Text(
          'Are you sure you want to delete "${lesson['title']}"? '
          'This action cannot be undone.',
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
    if (confirmed != true) return;
    try {
      await ApiLessonService.instance.deleteLesson(lesson['id'] as int);
      await _loadLessons();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lesson deleted successfully.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete lesson: $error')));
      }
    }
  }

  Future<void> _announce() async {
    final titleController = TextEditingController();
    final messageController = TextEditingController();

    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Announce to students'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: messageController,
                decoration: const InputDecoration(labelText: 'Message'),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (sent != true) return;

    final title = titleController.text.trim();
    final message = messageController.text.trim();
    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and message are required.')),
      );
      return;
    }

    try {
      final count = await ApiNotificationService.instance.announceToCourse(
        courseId: widget.courseId,
        title: title,
        message: message,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Announcement sent to $count student(s).')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send announcement: $error')),
        );
      }
    }
  }

  Future<void> _moveLesson(int index, int direction) async {
    final target = index + direction;
    if (target < 0 || target >= _lessons.length) return;

    final reordered = List<Map<String, dynamic>>.from(_lessons);
    final item = reordered.removeAt(index);
    reordered.insert(target, item);

    try {
      await ApiLessonService.instance.reorderLessons(
        courseId: widget.courseId,
        lessonIds: reordered
            .map((l) => (l['id'] as num).toInt())
            .toList(),
      );
      setState(() => _lessons = reordered);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not reorder lessons: $error')),
        );
      }
    }
  }

  Future<void> _addMaterialLink(Map<String, dynamic> lesson) async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    String kind = 'link';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Add material'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'link', child: Text('Link')),
                    DropdownMenuItem(value: 'note', child: Text('Note')),
                    DropdownMenuItem(value: 'pdf', child: Text('PDF (URL)')),
                  ],
                  onChanged: (v) => setDialogState(() => kind = v ?? 'link'),
                ),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                if (kind != 'note')
                  TextField(
                    controller: urlController,
                    decoration: const InputDecoration(labelText: 'URL'),
                    keyboardType: TextInputType.url,
                  )
                else
                  TextField(
                    controller: urlController,
                    decoration: const InputDecoration(labelText: 'Note text'),
                    maxLines: 3,
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;

    final title = titleController.text.trim();
    final url = urlController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title is required.')),
      );
      return;
    }

    try {
      await ApiLessonService.instance.addLessonMaterial(
        lessonId: (lesson['id'] as num).toInt(),
        type: kind,
        title: title,
        url: url.isEmpty ? null : url,
      );
      await _loadLessons();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Material added.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add material: $error')),
        );
      }
    }
  }

  Future<void> _uploadMaterial(Map<String, dynamic> lesson) async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Select material file',
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'mp3', 'm4a', 'mp4'],
    );
    if (file == null) return;
    if (file.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read the selected file.')),
      );
      return;
    }

    try {
      await ApiLessonService.instance.uploadLessonMaterial(
        lessonId: (lesson['id'] as num).toInt(),
        filePath: file.path!,
        fileName: file.name,
        title: file.name,
      );
      await _loadLessons();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File uploaded successfully.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $error')),
        );
      }
    }
  }

  Future<void> _deleteMaterial(Map<String, dynamic> material) async {
    final id = material['id'];
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete material?'),
        content: Text('Remove "${material['title'] ?? 'this material'}"?'),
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
    if (confirmed != true) return;
    try {
      await ApiLessonService.instance.deleteLessonMaterial((id as num).toInt());
      await _loadLessons();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete material: $error')),
        );
      }
    }
  }

  void _showLessonDetails(Map<String, dynamic> lesson) {
    final materials = (lesson['materials'] as List?) ?? [];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text((lesson['title'] ?? '').toString()),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((lesson['description'] ?? '').toString().isNotEmpty) ...[
                  Text((lesson['description'] ?? '').toString()),
                  const SizedBox(height: 12),
                ],
                if ((lesson['content'] ?? '').toString().isNotEmpty) ...[
                  Text((lesson['content'] ?? '').toString()),
                  const SizedBox(height: 12),
                ],
                if (materials.isNotEmpty) ...[
                  const Divider(),
                  const Text(
                    'Materials:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...materials.map((material) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(_materialIcon(material['type']?.toString() ?? '')),
                        title: Text((material['title'] ?? '').toString()),
                        subtitle: Text(
                          (material['type'] ?? '').toString().toUpperCase(),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if ((material['url'] ?? '').toString().isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.open_in_new, size: 18),
                                onPressed: () => _openMaterialUrl(
                                    context, material['url']?.toString() ?? ''),
                              ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                              onPressed: () => _deleteMaterial(material),
                            ),
                          ],
                        ),
                      )),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _addMaterialLink(lesson);
            },
            icon: const Icon(Icons.add_link, size: 18),
            label: const Text('Add link/note'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _uploadMaterial(lesson);
            },
            icon: const Icon(Icons.upload_file, size: 18),
            label: const Text('Upload file'),
          ),
        ],
      ),
    );
  }

  Future<void> _openMaterialUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this material.')),
        );
      }
    }
  }

  IconData _materialIcon(String type) {
    switch (type) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'note':
        return Icons.note;
      case 'image':
        return Icons.image;
      case 'audio':
        return Icons.audiotrack;
      case 'video':
        return Icons.videocam;
      case 'link':
        return Icons.link;
      default:
        return Icons.insert_drive_file;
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
        title: Text('Lessons · ${widget.courseTitle}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.campaign_outlined),
            tooltip: 'Announce to students',
            onPressed: _announce,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addLesson(context),
        icon: const Icon(Icons.add),
        label: const Text('New lesson'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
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
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _loadLessons,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : _lessons.isEmpty
          ? const Center(
              child: Text('No lessons yet. Add a lesson to begin.'),
            )
          : RefreshIndicator(
              onRefresh: _loadLessons,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: _lessons.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final lesson = _lessons[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text((lesson['title'] ?? '').toString()),
                      subtitle: Text(
                        (lesson['description'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_upward, size: 18),
                            tooltip: 'Move up',
                            onPressed: index > 0
                                ? () => _moveLesson(index, -1)
                                : null,
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_downward, size: 18),
                            tooltip: 'Move down',
                            onPressed: index < _lessons.length - 1
                                ? () => _moveLesson(index, 1)
                                : null,
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _editLesson(context, lesson);
                              } else if (value == 'delete') {
                                _deleteLesson(context, lesson);
                              } else if (value == 'view') {
                                _showLessonDetails(lesson);
                              } else if (value == 'material') {
                                _addMaterialLink(lesson);
                              } else if (value == 'upload') {
                                _uploadMaterial(lesson);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'view',
                                child: Text('View details'),
                              ),
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              const PopupMenuItem(
                                value: 'material',
                                child: Text('Add link/note material'),
                              ),
                              const PopupMenuItem(
                                value: 'upload',
                                child: Text('Upload file material'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete', style: TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      onTap: () => _showLessonDetails(lesson),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

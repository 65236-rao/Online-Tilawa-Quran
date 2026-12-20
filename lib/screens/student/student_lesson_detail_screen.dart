import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api/api_lesson_service.dart';
import '../../services/api/api_progress_service.dart';
import '../../theme/app_theme.dart';

class StudentLessonDetailScreen extends StatefulWidget {
  final Map<String, dynamic> lesson;

  const StudentLessonDetailScreen({super.key, required this.lesson});

  @override
  State<StudentLessonDetailScreen> createState() => _StudentLessonDetailScreenState();
}

class _StudentLessonDetailScreenState extends State<StudentLessonDetailScreen> {
  bool _materialsLoading = false;
  List<Map<String, dynamic>> _materials = [];
  String? _progressStatus;
  bool _progressLoading = false;

  int get _lessonId =>
      ((widget.lesson['id'] ?? widget.lesson['lesson_id']) as num?)?.toInt() ??
      0;

  List<Map<String, dynamic>> _siblings = [];

  @override
  void initState() {
    super.initState();
    _loadSiblings();
    _loadMaterials();
    _loadProgress();
  }

  Future<void> _loadSiblings() async {
    final courseId =
        (widget.lesson['course_id'] as num?)?.toInt() ?? 0;
    if (courseId == 0) return;
    try {
      final lessons =
          await ApiLessonService.instance.getLessons(courseId);
      if (!mounted) return;
      setState(() => _siblings = lessons);
    } catch (_) {}
  }

  Map<String, dynamic>? _siblingByOffset(int offset) {
    if (_siblings.isEmpty) return null;
    final index = _siblings.indexWhere(
      (l) => ((l['id'] ?? l['lesson_id']) as num?)?.toInt() == _lessonId,
    );
    if (index < 0) return null;
    final target = index + offset;
    if (target < 0 || target >= _siblings.length) return null;
    return _siblings[target];
  }

  void _openSibling(Map<String, dynamic> lesson) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => StudentLessonDetailScreen(lesson: lesson)),
    );
  }

  Future<void> _loadProgress() async {
    final lessonId = _lessonId;
    if (lessonId == 0) return;
    setState(() => _progressLoading = true);

    try {
      final progress = await apiProgressService.getCourseProgress(
        (widget.lesson['course_id'] as num?)?.toInt() ?? 0,
      );
      if (!mounted) return;

      final lessons = progress['lessons'] as List<dynamic>? ?? [];
      for (final l in lessons) {
        if ((l['lesson_id'] as num).toInt() == lessonId) {
          setState(() => _progressStatus = (l['status'] ?? 'not_started').toString());
          break;
        }
      }
    } catch (e) {
      debugPrint('Failed to load progress: $e');
    } finally {
      if (mounted) setState(() => _progressLoading = false);
    }
  }

  Future<void> _loadMaterials() async {
    final lessonId = _lessonId;
    if (lessonId == 0) {
      setState(() => _materialsLoading = false);
      return;
    }
    setState(() => _materialsLoading = true);

    try {
      final materials = await ApiLessonService.instance.getLessonMaterials(lessonId);
      if (!mounted) return;
      setState(() {
        _materials = materials;
        _materialsLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _materialsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.lesson['title'] ??
            widget.lesson['lesson_title'] ??
            '')
        .toString();
    final description = (widget.lesson['description'] ?? '').toString();
    final content = (widget.lesson['content'] ?? '').toString();
    final lessonOrder = (widget.lesson['lesson_order'] as num?)?.toInt() ?? 1;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.ink,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LessonHeader(lessonOrder: lessonOrder, title: title),
                  const SizedBox(height: 24),
                  if (description.isNotEmpty) ...[
                    _SectionCard(
                      title: 'Description',
                      icon: Icons.description_outlined,
                      child: Text(
                        description,
                        style: const TextStyle(fontSize: 15, height: 1.6, color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _SectionCard(
                    title: 'Lesson Content',
                    icon: Icons.menu_book_outlined,
                    child: content.isNotEmpty
                        ? Text(
                            content,
                            style: const TextStyle(fontSize: 15, height: 1.7, color: AppColors.ink),
                          )
                        : const Text(
                            'No content added for this lesson yet.',
                            style: TextStyle(fontSize: 15, height: 1.6, color: AppColors.muted),
                          ),
                  ),
                  const SizedBox(height: 16),
                  _buildProgressSection(),
                  const SizedBox(height: 16),
                  _buildLessonNav(),
                  const SizedBox(height: 16),
                  _buildMaterialsSection(),
                  const SizedBox(height: 24),
                  _LearningTipCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressSection() {
    final lessonId = _lessonId;
    final courseId = (widget.lesson['course_id'] as num?)?.toInt() ?? 0;

    if (_progressLoading) {
      return _SectionCard(
        title: 'Your Progress',
        icon: Icons.track_changes_outlined,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(color: AppColors.emerald),
          ),
        ),
      );
    }

    String statusText;
    IconData statusIcon;
    Color statusColor;
    bool isCompleted = _progressStatus == 'completed';
    bool isInProgress = _progressStatus == 'in_progress';

    if (isCompleted) {
      statusText = 'Completed';
      statusIcon = Icons.check_circle;
      statusColor = AppColors.emerald;
    } else if (isInProgress) {
      statusText = 'In Progress';
      statusIcon = Icons.play_circle;
      statusColor = AppColors.gold;
    } else {
      statusText = 'Not Started';
      statusIcon = Icons.radio_button_unchecked;
      statusColor = AppColors.muted;
    }

    return _SectionCard(
      title: 'Your Progress',
      icon: Icons.track_changes_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: 28),
              const SizedBox(width: 12),
              Text(
                statusText,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (!isCompleted) ...[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _updateProgress(lessonId, 'in_progress'),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Mark In Progress'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _updateProgress(lessonId, 'completed'),
                    icon: const Icon(Icons.check),
                    label: const Text('Mark Complete'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ] else ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateProgress(lessonId, 'not_started'),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset Progress'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: courseId > 0 ? () => _continueToNextLesson(courseId) : null,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Next Lesson'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _updateProgress(int lessonId, String status) async {
    setState(() => _progressLoading = true);

    try {
      final result = await apiProgressService.updateProgress(
        lessonId: lessonId,
        status: status,
      );

      if (!mounted) return;

      setState(() => _progressStatus = status);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Progress updated successfully'),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update progress: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _progressLoading = false);
    }
  }

  Future<void> _continueToNextLesson(int courseId) async {
    setState(() => _progressLoading = true);

    try {
      final result = await apiProgressService.getNextLesson(courseId);

      if (!mounted) return;

      if (result['lesson'] != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentLessonDetailScreen(lesson: result['lesson']),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No more lessons in this course'),
            backgroundColor: AppColors.gold,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to get next lesson: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _progressLoading = false);
    }
  }

  Widget _buildLessonNav() {
    final prev = _siblingByOffset(-1);
    final next = _siblingByOffset(1);
    if (prev == null && next == null) return const SizedBox.shrink();

    Widget navButton(Map<String, dynamic>? lesson, bool isNext) {
      final enabled = lesson != null;
      final label = isNext ? 'Next Lesson' : 'Previous Lesson';
      final icon = isNext ? Icons.arrow_forward : Icons.arrow_back;
      return Expanded(
        child: OutlinedButton.icon(
          onPressed: enabled ? () => _openSibling(lesson) : null,
          icon: Icon(icon, size: 18),
          label: Text(
            enabled
                ? '$label: ${(lesson['title'] ?? lesson['lesson_title'] ?? '').toString()}'
                : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.emerald,
            disabledForegroundColor: AppColors.muted,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          ),
        ),
      );
    }

    return Row(
      children: [
        navButton(prev, false),
        if (prev != null && next != null) const SizedBox(width: 12),
        if (next != null) navButton(next, true),
      ],
    );
  }

  Widget _buildMaterialsSection() {
    if (_materialsLoading) {
      return _SectionCard(
        title: 'Lesson Materials',
        icon: Icons.folder_open_outlined,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(color: AppColors.emerald),
          ),
        ),
      );
    }

    if (_materials.isEmpty) {
      return _SectionCard(
        title: 'Lesson Materials',
        icon: Icons.folder_open_outlined,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.ivoryLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: const Center(
            child: Column(
              children: [
                Icon(Icons.insert_drive_file_outlined, size: 48, color: AppColors.muted),
                SizedBox(height: 12),
                Text(
                  'No materials attached to this lesson.',
                  style: TextStyle(color: AppColors.muted, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _SectionCard(
      title: 'Lesson Materials (${_materials.length})',
      icon: Icons.folder_open_outlined,
      child: Column(
        children: _materials.map((material) => _MaterialTile(material: material)).toList(),
      ),
    );
  }
}

class _LessonHeader extends StatelessWidget {
  final int lessonOrder;
  final String title;

  const _LessonHeader({required this.lessonOrder, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.emerald, Color(0xFF194637)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'Lesson $lessonOrder',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 11,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.auto_awesome_rounded, color: AppColors.gold),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E5DA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F6EF),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(
                bottom: BorderSide(color: const Color(0xFFE8E5DA)),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.emerald, size: 22),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _MaterialTile extends StatelessWidget {
  final Map<String, dynamic> material;

  const _MaterialTile({required this.material});

  @override
  Widget build(BuildContext context) {
    final type = (material['type'] ?? '').toString();
    final title = (material['title'] ?? '').toString();
    final url = (material['url'] ?? '').toString();
    final filePath = (material['file_path'] ?? '').toString();

    final hasUrl = url.isNotEmpty;
    final hasFile = filePath.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.ivoryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _typeColor(type).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_typeIcon(type), color: _typeColor(type), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _typeLabel(type),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (hasUrl || hasFile) ...[
            FilledButton.tonalIcon(
              onPressed: () => _openMaterial(context),
              icon: Icon(hasUrl ? Icons.open_in_new : Icons.insert_drive_file, size: 16),
              label: Text(hasUrl ? 'Open' : 'View'),
              style: FilledButton.styleFrom(
                backgroundColor: _typeColor(type).withValues(alpha: 0.15),
                foregroundColor: _typeColor(type),
                minimumSize: const Size(80, 36),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Unavailable',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'pdf':
        return Colors.red;
      case 'note':
        return Colors.blue;
      case 'image':
        return Colors.green;
      case 'audio':
        return Colors.orange;
      case 'video':
        return Colors.purple;
      case 'link':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData _typeIcon(String type) {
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

  String _typeLabel(String type) {
    switch (type) {
      case 'pdf':
        return 'PDF Document';
      case 'note':
        return 'Notes';
      case 'image':
        return 'Image';
      case 'audio':
        return 'Audio';
      case 'video':
        return 'Video';
      case 'link':
        return 'External Link';
      default:
        return 'Material';
    }
  }

  Future<void> _openMaterial(BuildContext context) async {
    final url = (material['url'] ?? '').toString();
    final filePath = (material['file_path'] ?? '').toString();

    if (url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    } else if (filePath.isNotEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File: $filePath')),
      );
    }
  }
}

class _LearningTipCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EBDD),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DFC9)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: AppColors.emerald, size: 23),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A little consistency goes a long way',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Set aside regular time for learning and review '
                  'each lesson before moving forward.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
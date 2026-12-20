import 'package:flutter/material.dart';

import '../../services/api/api_result_service.dart';
import '../../theme/app_theme.dart';

num _n(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

class TeacherResultsScreen extends StatefulWidget {
  const TeacherResultsScreen({super.key});

  @override
  State<TeacherResultsScreen> createState() => _TeacherResultsScreenState();
}

class _TeacherResultsScreenState extends State<TeacherResultsScreen> {
  final _api = ApiResultService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _results = [];
  List<Map<String, dynamic>> _courses = [];
  Map<String, dynamic> _summary = {};
  int? _courseFilter;
  String _typeFilter = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getTeacherResults(
        courseId: _courseFilter,
        type: _typeFilter,
        query: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _results = ((data['results'] as List?) ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _courses = ((data['courses'] as List?) ?? [])
            .map((e) => (e as Map).cast<String, dynamic>())
            .toList();
        _summary = (data['summary'] as Map?)?.cast<String, dynamic>() ?? {};
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: const Text('Results'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _filters(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? ListView(children: [
                            const SizedBox(height: 120),
                            Center(child: Text('Could not load results.\n$_error', textAlign: TextAlign.center)),
                            TextButton(onPressed: _load, child: const Text('Retry')),
                          ])
                        : _results.isEmpty
                            ? ListView(children: const [
                                SizedBox(height: 120),
                                Center(child: Text('No results yet for your courses.')),
                              ])
                            : ListView(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                children: [
                                  _summaryRow(),
                                  const SizedBox(height: 12),
                                  ..._results.map(_resultTile),
                                ],
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    return Container(
      color: AppColors.ivoryLight,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search student name or email',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchCtrl.clear();
                  _load();
                },
              ),
            ),
            onSubmitted: (_) => _load(),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: _courseFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('All courses')),
                    ..._courses.map((c) => DropdownMenuItem<int?>(
                        value: _n(c['id']).toInt(),
                        child: Text((c['title'] ?? '').toString(),
                            overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) {
                    setState(() => _courseFilter = v);
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _typeFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    isDense: true,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('All')),
                    DropdownMenuItem(value: 'quiz', child: Text('Quizzes')),
                    DropdownMenuItem(value: 'assignment', child: Text('Assignments')),
                  ],
                  onChanged: (v) {
                    setState(() => _typeFilter = v ?? '');
                    _load();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow() {
    Widget chip(String label, String value, Color color) => Expanded(
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Text(value,
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w900, color: color)),
                  const SizedBox(height: 2),
                  Text(label,
                      style: const TextStyle(fontSize: 11, color: AppColors.muted),
                      textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        );
    final avg = _summary['average_percentage'];
    return Row(
      children: [
        chip('Results', '${_n(_summary['total_results']).toInt()}', AppColors.emerald),
        chip('Graded', '${_n(_summary['graded']).toInt()}', AppColors.emerald),
        chip('Pending', '${_n(_summary['pending']).toInt()}', AppColors.gold),
        chip('Avg %', avg == null ? '—' : '${_n(avg)}%', AppColors.secondaryGreen),
      ],
    );
  }

  Widget _resultTile(Map<String, dynamic> r) {
    final isQuiz = r['type'] == 'quiz';
    final graded = r['status'] == 'graded' && r['score'] != null;
    final score = _n(r['score']);
    final total = _n(r['total_marks']);
    final pct = total > 0 ? score / total * 100 : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _openDetail(r),
        leading: CircleAvatar(
          backgroundColor: isQuiz ? const Color(0x1A2E7D5B) : const Color(0x26C9A227),
          child: Icon(isQuiz ? Icons.quiz_outlined : Icons.assignment_outlined,
              color: isQuiz ? AppColors.emerald : AppColors.gold, size: 20),
        ),
        title: Text((r['student_name'] ?? 'Student').toString(),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        subtitle: Text(
          '${r['assessment_title'] ?? ''} · ${r['course_title'] ?? ''}\n'
          '${isQuiz ? 'Quiz' : 'Assignment'} · '
          '${graded ? '${score.toStringAsFixed(score % 1 == 0 ? 0 : 1)}/${total.toStringAsFixed(total % 1 == 0 ? 0 : 1)} (${pct.toStringAsFixed(0)}%)' : 'Pending grading'}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: !graded && !isQuiz
            ? TextButton(
                onPressed: () => _gradeDialog(r),
                child: const Text('Grade', style: TextStyle(color: AppColors.emerald)),
              )
            : Icon(
                graded ? Icons.check_circle_outline : Icons.hourglass_bottom_outlined,
                color: graded ? AppColors.emerald : AppColors.gold,
                size: 20,
              ),
      ),
    );
  }

  void _openDetail(Map<String, dynamic> r) {
    final graded = r['status'] == 'graded' && r['score'] != null;
    final score = _n(r['score']);
    final total = _n(r['total_marks']);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text((r['student_name'] ?? 'Student').toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${r['assessment_title'] ?? ''} · ${r['course_title'] ?? ''}',
                style: const TextStyle(color: AppColors.muted)),
            const Divider(height: 24),
            _kv('Type', r['type'] == 'quiz' ? 'Quiz' : 'Assignment'),
            _kv('Submitted', (r['submitted_at'] ?? '—').toString()),
            _kv('Status', graded ? 'Graded' : 'Pending'),
            if (graded) ...[
              _kv('Marks', '${score} / ${total.toStringAsFixed(total % 1 == 0 ? 0 : 1)}'),
              _kv('Percentage', '${(total > 0 ? score / total * 100 : 0).toStringAsFixed(1)}%'),
              _kv('Graded on', (r['graded_at'] ?? '—').toString()),
            ],
            if (r['feedback'] != null && r['feedback'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Feedback',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.emerald)),
              const SizedBox(height: 4),
              Text(r['feedback'].toString()),
            ],
            if (!graded && r['type'] == 'assignment') ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _gradeDialog(r);
                  },
                  icon: const Icon(Icons.grade_outlined),
                  label: const Text('Grade this submission'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _gradeDialog(Map<String, dynamic> r) {
    final gradeCtrl = TextEditingController();
    final feedbackCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Grade — ${(r['student_name'] ?? 'Student')}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: gradeCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Marks (0–100)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feedbackCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Feedback (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final grade = double.tryParse(gradeCtrl.text.trim());
              if (grade == null || grade < 0 || grade > 100) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Enter a valid mark between 0 and 100')));
                return;
              }
              Navigator.of(ctx).pop();
              try {
                await _api.gradeSubmission(
                    _n(r['id']).toInt(), grade, feedbackCtrl.text.trim());
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Grade saved.')));
                  _load();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Grading failed: $e')));
                }
              }
            },
            child: const Text('Save grade'),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 110,
                child: Text(k, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}

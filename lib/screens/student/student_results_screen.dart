import 'package:flutter/material.dart';

import '../../services/api/api_result_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';

num _n(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

class StudentResultsScreen extends StatefulWidget {
  /// True when shown as a bottom-navigation tab (no back button).
  final bool asTab;
  const StudentResultsScreen({super.key, this.asTab = false});

  @override
  State<StudentResultsScreen> createState() => _StudentResultsScreenState();
}

class _StudentResultsScreenState extends State<StudentResultsScreen> {
  final _api = ApiResultService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _results = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getMyResults();
      if (!mounted) return;
      setState(() {
        _results = ((data['results'] as List?) ?? [])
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
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              TPageHeader('My Results', showBack: !widget.asTab),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null) ...[
                const SizedBox(height: 100),
                Center(
                  child: Text(
                    'Could not load results.\n$_error',
                    textAlign: TextAlign.center,
                  ),
                ),
                TextButton(onPressed: _load, child: const Text('Retry')),
              ] else if (_results.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(32, 100, 32, 0),
                  child: Text(
                    'No assessment results yet.\nComplete a quiz or submit an '
                    'assignment to see results here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _summaryRow(),
                      const SizedBox(height: 20),
                      const TSectionTitle('Recent assessments'),
                      for (final r in _results) ...[
                        _resultCard(r),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow() {
    final avg = _summary['average_percentage'];
    final pct = avg == null ? 0.0 : _n(avg) / 100;
    final graded = _n(_summary['graded']).toInt();
    final total = _n(_summary['total_assessments']).toInt();
    final pending = _n(_summary['pending']).toInt();
    return TCard(
      child: Row(
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: pct.clamp(0.0, 1.0).toDouble(),
                  strokeWidth: 6,
                  color: AppColors.emerald,
                  backgroundColor: AppColors.paleGreen,
                ),
                Center(
                  child: Text(
                    avg == null ? '—' : '${_n(avg).round()}%',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Average score',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$graded of $total assessments graded'
                  '${pending > 0 ? ', $pending pending' : ''}.',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultCard(Map<String, dynamic> r) {
    final isQuiz = r['type'] == 'quiz';
    final graded = r['status'] == 'graded' && r['score'] != null;
    final score = _n(r['score']);
    final total = _n(r['total_marks']);
    final pct = total > 0 ? (score / total * 100) : 0.0;
    final submitted = (r['submitted_at'] ?? '').toString();
    final date = submitted.length >= 10 ? submitted.substring(0, 10) : '';

    final Widget badge;
    if (!graded) {
      badge = TChip.warning('Pending');
    } else if (pct < 50) {
      badge = TChip.danger('${pct.round()}%');
    } else {
      badge = TChip('${pct.round()}%');
    }

    return TCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _openDetail(r),
      child: Row(
        children: [
          TIconBox(
            isQuiz ? Icons.help_outline_rounded : Icons.assignment_rounded,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (r['assessment_title'] ?? 'Assessment').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    (r['course_title'] ?? '').toString(),
                    if (date.isNotEmpty) date,
                  ].where((e) => e.isNotEmpty).join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          badge,
        ],
      ),
    );
  }

  Future<void> _openDetail(Map<String, dynamic> r) async {
    if (r['type'] == 'quiz') {
      await _openQuizReview(r);
    } else {
      _openAssignmentDetail(r);
    }
  }

  void _openAssignmentDetail(Map<String, dynamic> r) {
    final graded = r['status'] == 'graded' && r['score'] != null;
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
            Text((r['assessment_title'] ?? 'Assignment').toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${r['course_title'] ?? ''} · Assignment',
                style: const TextStyle(color: AppColors.muted)),
            const Divider(height: 24),
            _row('Submitted', (r['submitted_at'] ?? '—').toString()),
            _row('Status', graded ? 'Graded' : 'Awaiting grade'),
            if (graded) ...[
              _row('Marks', '${_n(r['score'])} / ${_n(r['total_marks'])}'),
              _row('Percentage', '${(_n(r['score']) / _n(r['total_marks']) * 100).toStringAsFixed(1)}%'),
              _row('Graded on', (r['graded_at'] ?? '—').toString()),
            ],
            if (r['feedback'] != null && r['feedback'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Teacher feedback',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.emerald)),
              const SizedBox(height: 4),
              Text(r['feedback'].toString()),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openQuizReview(Map<String, dynamic> r) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    Map<String, dynamic> detail;
    try {
      detail = await _api.getQuizAttemptDetail(_n(r['id']).toInt());
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not load review: $e')));
      }
      return;
    }
    if (mounted) Navigator.of(context).pop();
    if (!mounted) return;

    final attempt = (detail['attempt'] as Map?)?.cast<String, dynamic>() ?? {};
    final review = ((detail['review'] as List?) ?? [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList();
    final score = _n(attempt['score']);
    final total = _n(attempt['total_marks']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Text((attempt['quiz_title'] ?? 'Quiz').toString(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                '${attempt['course_title'] ?? ''} · Score: ${score.toStringAsFixed(score % 1 == 0 ? 0 : 1)}/${total.toStringAsFixed(total % 1 == 0 ? 0 : 1)} (${total > 0 ? (score / total * 100).toStringAsFixed(0) : 0}%) · ${attempt['attempted_at'] ?? ''}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            const Divider(height: 24),
            ...review.map((q) {
              final correct = q['is_correct'] == true;
              final options = (q['options'] as List?) ?? [];
              final yourIdx = q['your_answer'] is num ? (q['your_answer'] as num).toInt() : null;
              final correctIdx = q['correct_index'] is num ? (q['correct_index'] as num).toInt() : null;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: correct ? const Color(0x0F2E7D5B) : const Color(0x0FC0392B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: correct ? AppColors.emerald.withValues(alpha: .3) : const Color(0x40C0392B)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Q${_n(q['question_index']).toInt() + 1}. ${q['question']}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    ...options.asMap().entries.map((e) {
                      final i = e.key;
                      final isYour = i == yourIdx;
                      final isCorrectOpt = i == correctIdx;
                      Color? bg;
                      if (isCorrectOpt) bg = const Color(0x332E7D5B);
                      if (isYour && !correct) bg = const Color(0x33C0392B);
                      return Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${e.value}${isYour ? '  ← your answer' : ''}${isCorrectOpt ? '  ✓' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            color: isYour && !correct ? const Color(0xFFC0392B) : AppColors.ink,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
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

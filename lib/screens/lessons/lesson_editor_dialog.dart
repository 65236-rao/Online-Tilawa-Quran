import 'package:flutter/material.dart';

Future<Map<String, dynamic>?> showLessonEditorDialog(
  BuildContext context, {
  Map<String, dynamic>? lesson,
  required int nextOrder,
}) async {
  final title = TextEditingController(
    text: (lesson?['title'] ?? '').toString(),
  );
  final content = TextEditingController(
    text: (lesson?['content'] ?? '').toString(),
  );
  final description = TextEditingController(
    text: (lesson?['description'] ?? '').toString(),
  );
  final objectives = TextEditingController(
    text: (lesson?['learningObjectives'] ?? '').toString(),
  );
  final arabicText = TextEditingController(
    text: (lesson?['arabicText'] ?? '').toString(),
  );
  final translation = TextEditingController(
    text: (lesson?['translation'] ?? '').toString(),
  );
  final examples = TextEditingController(
    text: (lesson?['examples'] ?? '').toString(),
  );
  final exercises = TextEditingController(
    text: (lesson?['exercises'] ?? '').toString(),
  );
  final videoUrl = TextEditingController(
    text: (lesson?['videoUrl'] ?? '').toString(),
  );
  final materials = TextEditingController(
    text: ((lesson?['materials'] as List?) ?? const []).join('\n'),
  );
  final order = TextEditingController(
    text: ((lesson?['order'] as num?)?.toInt() ?? nextOrder).toString(),
  );
  final formKey = GlobalKey<FormState>();

  final result = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(lesson == null ? 'Add lesson' : 'Edit lesson'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title'),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a lesson title.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: content,
                  minLines: 5,
                  maxLines: 12,
                  decoration: const InputDecoration(
                    labelText: 'Lesson content',
                    alignLabelWithHint: true,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter lesson content.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: description,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: objectives,
                  minLines: 2,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Learning objectives',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: arabicText,
                  textDirection: TextDirection.rtl,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Arabic text (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: translation,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Translation or gloss (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: examples,
                  minLines: 2,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Examples (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: exercises,
                  minLines: 2,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Practice exercises (optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: materials,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Material links (one URL per line)',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: videoUrl,
                  decoration: const InputDecoration(
                    labelText: 'Video URL (optional)',
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: order,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Order'),
                  validator: (value) {
                    final parsed = int.tryParse((value ?? '').trim());
                    return parsed == null || parsed < 1
                        ? 'Enter a positive whole number.'
                        : null;
                  },
                ),
              ],
            ),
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
            if (formKey.currentState?.validate() != true) return;
            final parsedOrder = int.tryParse(order.text.trim());
            if (parsedOrder == null) return;
            Navigator.pop(dialogContext, {
              'title': title.text.trim(),
              'content': content.text.trim(),
              'description': description.text.trim(),
              'learningObjectives': objectives.text.trim(),
              'arabicText': arabicText.text.trim(),
              'translation': translation.text.trim(),
              'examples': examples.text.trim(),
              'exercises': exercises.text.trim(),
              'materials': materials.text
                  .split('\n')
                  .map((value) => value.trim())
                  .where((value) => value.isNotEmpty)
                  .toList(),
              'videoUrl': videoUrl.text.trim(),
              'order': parsedOrder,
            });
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );

  title.dispose();
  content.dispose();
  description.dispose();
  objectives.dispose();
  arabicText.dispose();
  translation.dispose();
  examples.dispose();
  exercises.dispose();
  videoUrl.dispose();
  materials.dispose();
  order.dispose();
  return result;
}

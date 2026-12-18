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
  final order = TextEditingController(
    text: ((lesson?['lesson_order'] as num?)?.toInt() ?? nextOrder).toString(),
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
              'lesson_order': parsedOrder,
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
  order.dispose();
  return result;
}

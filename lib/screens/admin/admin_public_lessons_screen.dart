import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';

class AdminPublicLessonsScreen extends StatelessWidget {
  const AdminPublicLessonsScreen({super.key});

  Future<void> _edit(
    BuildContext context, {
    Map<String, dynamic>? lesson,
  }) async {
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
      text: ((lesson?['order'] as num?)?.toInt() ?? 1).toString(),
    );
    final published = ValueNotifier<bool>(lesson?['published'] == true);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(lesson == null ? 'Add free lesson' : 'Edit free lesson'),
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
                  minLines: 5,
                  maxLines: 12,
                  decoration: const InputDecoration(labelText: 'Content'),
                ),
                TextField(
                  controller: order,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Order'),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: published,
                  builder: (context, value, _) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Published for everyone'),
                    value: value,
                    onChanged: (next) => published.value = next,
                  ),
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
                'order': parsedOrder,
                'published': published.value,
              });
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    title.dispose();
    description.dispose();
    content.dispose();
    order.dispose();
    published.dispose();
    if (result == null) return;
    try {
      if (lesson == null) {
        await Backend.instance.publicLessons.create(result);
      } else {
        await Backend.instance.publicLessons.update(
          lesson['id'] as String,
          result,
        );
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save free lesson: $error')),
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    Map<String, dynamic> lesson,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete public lesson?'),
        content: Text('Delete "${lesson['title']}"?'),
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
      await Backend.instance.publicLessons.delete(lesson['id'] as String);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete free lesson: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Free Introductory Lessons')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('Add lesson'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Backend.instance.publicLessons.watchAll(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load free lessons: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: snapshot.data!.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final lesson = snapshot.data![index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${lesson['order']}')),
                  title: Text((lesson['title'] ?? '').toString()),
                  subtitle: Text(
                    lesson['published'] == true ? 'Published' : 'Draft',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') {
                        _edit(context, lesson: lesson);
                      } else if (action == 'delete') {
                        _delete(context, lesson);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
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

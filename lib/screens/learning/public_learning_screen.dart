import 'package:flutter/material.dart';

import '../../services/backend/backend.dart';
import '../../theme/app_theme.dart';

class PublicLearningScreen extends StatelessWidget {
  const PublicLearningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(title: const Text('Free Introductory Lessons')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Backend.instance.publicLessons.watchPublished(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Could not load free lessons: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final lessons = snapshot.data!;
          if (lessons.isEmpty) {
            return const Center(
              child: Text(
                'Free lessons are being prepared. Please check back.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: lessons.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: CircleAvatar(child: Text('${index + 1}')),
                  title: Text((lesson['title'] ?? '').toString()),
                  subtitle: Text(
                    (lesson['description'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text((lesson['title'] ?? '').toString()),
                      content: SizedBox(
                        width: 560,
                        child: SingleChildScrollView(
                          child: Text(
                            [
                              if ((lesson['description'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                lesson['description'].toString(),
                              if ((lesson['content'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                lesson['content'].toString(),
                              if ((lesson['learningObjectives'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                'Learning objectives:\n${lesson['learningObjectives']}',
                              if ((lesson['arabicText'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                'Arabic text:\n${lesson['arabicText']}',
                              if ((lesson['translation'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                'Translation or gloss:\n${lesson['translation']}',
                              if ((lesson['examples'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                'Examples:\n${lesson['examples']}',
                              if ((lesson['exercises'] ?? '')
                                  .toString()
                                  .isNotEmpty)
                                'Practice:\n${lesson['exercises']}',
                            ].join('\n\n'),
                          ),
                        ),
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

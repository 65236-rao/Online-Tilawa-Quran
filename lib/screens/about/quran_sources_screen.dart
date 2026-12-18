import 'package:flutter/material.dart';

/// Credits and licenses for the bundled Quran data and fonts.
class QuranSourcesScreen extends StatelessWidget {
  const QuranSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);

    Widget section(String title, String body) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: titleStyle),
            const SizedBox(height: 4),
            Text(body),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Sources and licenses'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          section(
            'Arabic text',
            'Uthmani text from The Noble Quran Encyclopedia '
                '(quranenc.com), packaged as JSON by the quran-json project '
                '(Risan Bagja Pradana), licensed CC BY-SA 4.0. The text is '
                'displayed without modification.',
          ),
          section(
            'English translation',
            'Saheeh International (Umm Muhammad), as distributed by '
                'Tanzil.net.',
          ),
          section(
            'Urdu translation',
            "Abul A'la Maududi, as distributed by Tanzil.net.",
          ),
          section(
            'Fonts',
            'Amiri Quran (The Amiri Project Authors) and Noto Nastaliq Urdu '
                '(The Noto Project Authors), both under the SIL Open Font '
                'License 1.1.',
          ),
          section(
            'Accuracy',
            'Please verify important recitation and rulings against a '
                'printed mushaf and a qualified teacher. If you find an '
                'error, please report it to the developers.',
          ),
          section(
            'Privacy',
            'Bookmarks, reading position and display settings are stored '
                'only on your device.',
          ),
        ],
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/models/quran_models.dart';
import 'package:online_quran_flutter/screens/home/home_screen.dart';

/// Builds a tiny 114-surah fixture (1 verse each) so the parser can be tested
/// without the real data files.
String _fixture({String translationPrefix = 'T'}) {
  final surahs = List<Map<String, dynamic>>.generate(114, (i) {
    final id = i + 1;
    return <String, dynamic>{
      'id': id,
      'name': 'name$id',
      'transliteration': 'Surah $id',
      'translation': 'Meaning $id',
      'type': id % 2 == 0 ? 'medinan' : 'meccan',
      'total_verses': 1,
      'verses': [
        {'id': 1, 'text': 'ar$id', 'translation': '$translationPrefix$id'},
      ],
    };
  });
  return jsonEncode(surahs);
}

void main() {
  group('parseQuranJson', () {
    test('parses 114 surahs and merges both translations', () {
      final result = parseQuranJson([
        _fixture(),
        _fixture(translationPrefix: 'U'),
      ]);
      expect(result.length, 114);
      expect(result.first.verses.first.english, 'T1');
      expect(result.first.verses.first.urdu, 'U1');
      expect(result[1].revelationLabel, 'Medinan');
    });

    test('rejects data that does not contain 114 surahs', () {
      expect(
        () => parseQuranJson(['[]', '[]']),
        throwsA(isA<FormatException>()),
      );
    });
  });

  testWidgets('Home screen shows the main shortcuts', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    expect(find.text('Quick Access'), findsOneWidget);
    expect(find.text('Bookmarks'), findsOneWidget);
    expect(find.text('Daily Goal'), findsOneWidget);
  });
}

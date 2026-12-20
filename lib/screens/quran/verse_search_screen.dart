import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/tilawa_ui.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import 'surah_reader_screen.dart';

/// Search the translations, or jump straight to a verse by typing "2:255".
class VerseSearchScreen extends StatefulWidget {
  const VerseSearchScreen({super.key});

  @override
  State<VerseSearchScreen> createState() => _VerseSearchScreenState();
}

class _VerseSearchScreenState extends State<VerseSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<Surah> _surahs = const <Surah>[];
  bool _loading = true;
  bool _failed = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    QuranRepository.instance
        .load()
        .then((s) {
          if (!mounted) return;
          setState(() {
            _surahs = s;
            _loading = false;
          });
        })
        .catchError((Object _) {
          if (!mounted) return;
          setState(() {
            _failed = true;
            _loading = false;
          });
        });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value);
    });
  }

  void _openVerse(Surah surah, int verse) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(surah: surah, initialVerse: verse),
      ),
    );
  }

  /// Parses "2:255" style references. Returns null if not a valid reference.
  ({Surah surah, int verse})? _parseReference(String q) {
    final m = RegExp(r'^\s*(\d{1,3})\s*[:.]\s*(\d{1,3})\s*$').firstMatch(q);
    if (m == null) return null;
    final s = int.parse(m.group(1)!);
    final v = int.parse(m.group(2)!);
    if (s < 1 || s > _surahs.length) return null;
    final surah = _surahs[s - 1];
    if (v < 1 || v > surah.verses.length) return null;
    return (surah: surah, verse: v);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_failed) {
      body = const Center(child: Text('Could not load the Quran data.'));
    } else {
      final ref = _parseReference(_query);
      final hits = ref == null
          ? QuranRepository.instance.search(_query)
          : const <SearchHit>[];

      if (ref != null) {
        body = ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.arrow_forward),
              title: Text(
                'Go to ${ref.surah.transliteration} '
                '${ref.surah.number}:${ref.verse}',
              ),
              onTap: () => _openVerse(ref.surah, ref.verse),
            ),
          ],
        );
      } else if (_query.trim().length < 3) {
        body = const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Type at least 3 letters to search the English or Urdu '
              'translation,\nor a reference like 2:255.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      } else if (hits.isEmpty) {
        body = const Center(child: Text('No verses found.'));
      } else {
        body = ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          itemCount: hits.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            if (i == 0) {
              return Text(
                '${hits.length}${hits.length >= 100 ? '+' : ''} results for "${_query.trim()}"',
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              );
            }
            final h = hits[i - 1];
            final isUrdu = h.language == 'Urdu';
            return TCard(
              padding: const EdgeInsets.all(14),
              onTap: () => _openVerse(h.surah, h.verse.number),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${h.surah.transliteration} '
                          '${h.surah.number}:${h.verse.number}',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward,
                          size: 16, color: AppColors.ink),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    h.verse.arabic,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'AmiriQuran',
                      fontSize: 20,
                      height: 1.9,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    h.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textDirection:
                        isUrdu ? TextDirection.rtl : TextDirection.ltr,
                    style: isUrdu
                        ? const TextStyle(
                            fontFamily: 'NotoNastaliqUrdu',
                            height: 2,
                            fontSize: 13,
                            color: AppColors.ink,
                          )
                        : const TextStyle(
                            fontSize: 13,
                            color: AppColors.ink,
                            height: 1.4,
                          ),
                  ),
                ],
              ),
            );
          },
        );
      }
    }

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back, color: AppColors.ink),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Text(
                    'Search verses',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: 'Search translation or type 2:255',
                  prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: AppColors.emerald, width: 1.5),
                  ),
                ),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

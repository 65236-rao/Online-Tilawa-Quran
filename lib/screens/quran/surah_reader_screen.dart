import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../models/quran_models.dart';
import '../../services/quran_repository.dart';
import '../../services/recitation_service.dart';
import '../../services/user_state_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';

/// Reads one surah: Arabic text with optional English and Urdu translations.
/// Saves the reading position and supports bookmarks, entirely on-device.
class SurahReaderScreen extends StatefulWidget {
  final Surah surah;
  final int initialVerse;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialVerse = 1,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _positionsListener =
      ItemPositionsListener.create();
  final UserStateService _state = UserStateService.instance;

  Timer? _saveTimer;
  int _currentVerse = 1;

  @override
  void initState() {
    super.initState();
    _currentVerse = widget.initialVerse;
    _positionsListener.itemPositions.addListener(_onPositionsChanged);
    RecitationService.instance.addListener(_onAudioChanged);
  }

  int? _lastAudioVerse;

  /// Keeps the verse that is being recited in view.
  void _onAudioChanged() {
    final r = RecitationService.instance;
    if (!mounted) return;
    if (r.error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(r.error!)));
      r.error = null;
    }
    if (r.surah != widget.surah.number || r.verse == null) {
      _lastAudioVerse = null;
      return;
    }
    if (r.verse != _lastAudioVerse && _scrollController.isAttached) {
      _lastAudioVerse = r.verse;
      _scrollController.scrollTo(
        index: r.verse!, // item 0 is the header, so verse n is item n
        duration: const Duration(milliseconds: 400),
        alignment: 0.05,
      );
    }
  }

  void _onPositionsChanged() {
    final positions = _positionsListener.itemPositions.value;
    int? minIndex;
    for (final p in positions) {
      if (p.itemTrailingEdge <= 0) continue;
      if (minIndex == null || p.index < minIndex) minIndex = p.index;
    }
    if (minIndex == null) return;

    final verses = widget.surah.verses;
    // Item 0 is the header; item i (i >= 1) is verses[i - 1].
    final safeIndex = minIndex < 1 ? 1 : minIndex;
    final verseIndex = safeIndex > verses.length ? verses.length : safeIndex;
    _currentVerse = verses[verseIndex - 1].number;

    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), _saveLastRead);
  }

  void _saveLastRead() {
    _state.setLastRead(widget.surah.number, _currentVerse);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    RecitationService.instance.removeListener(_onAudioChanged);
    scheduleMicrotask(() => RecitationService.instance.stop());
    _positionsListener.itemPositions.removeListener(_onPositionsChanged);
    final surah = widget.surah.number;
    final verse = _currentVerse;
    // Deferred so listeners are not notified while the widget tree is being
    // torn down.
    scheduleMicrotask(() => _state.setLastRead(surah, verse));
    super.dispose();
  }

  Future<void> _pickSurah() async {
    final navigator = Navigator.of(context);
    final List<Surah> surahs;
    try {
      surahs = await QuranRepository.instance.load();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final picked = await showModalBottomSheet<Surah>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivory,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (ctx, controller) => ListView.builder(
          controller: controller,
          itemCount: surahs.length,
          itemBuilder: (ctx, i) {
            final s = surahs[i];
            return ListTile(
              selected: s.number == widget.surah.number,
              leading: StarBadge(label: '${s.number}', size: 38),
              title: Text(
                s.transliteration,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(s.englishMeaning),
              trailing: Text(
                s.arabicName,
                style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 22),
              ),
              onTap: () => Navigator.pop(ctx, s),
            );
          },
        ),
      ),
    );
    if (picked != null && picked.number != widget.surah.number) {
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => SurahReaderScreen(surah: picked),
        ),
      );
    }
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListenableBuilder(
          listenable: _state,
          builder: (ctx, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reading settings',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('English translation'),
                  subtitle: const Text('Saheeh International'),
                  value: _state.showEnglish,
                  onChanged: _state.setShowEnglish,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Urdu translation'),
                  subtitle: const Text("Abul A'la Maududi"),
                  value: _state.showUrdu,
                  onChanged: _state.setShowUrdu,
                ),
                const SizedBox(height: 8),
                const Text('Reciter'),
                ListenableBuilder(
                  listenable: RecitationService.instance,
                  builder: (ctx, _) => DropdownButton<String>(
                    isExpanded: true,
                    value: RecitationService.instance.reciter.id,
                    items: [
                      for (final r in RecitationService.reciters)
                        DropdownMenuItem(value: r.id, child: Text(r.name)),
                    ],
                    onChanged: (id) {
                      if (id == null) return;
                      RecitationService.instance.setReciter(
                        RecitationService.reciters.firstWhere(
                          (r) => r.id == id,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Arabic text size'),
                Slider(
                  min: 22,
                  max: 44,
                  divisions: 11,
                  label: _state.arabicFontSize.round().toString(),
                  value: _state.arabicFontSize.clamp(22, 44).toDouble(),
                  onChanged: _state.setArabicFontSize,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    final startIndex = widget.initialVerse <= 1
        ? 0
        : widget.initialVerse.clamp(1, surah.verses.length).toInt();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: InkWell(
          onTap: _pickSurah,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    surah.transliteration,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down),
              ],
            ),
          ),
        ),
        actions: [
          ListenableBuilder(
            listenable: _state,
            builder: (context, _) {
              final marked = _state.isBookmarked(surah.number, _currentVerse);
              return IconButton(
                tooltip: marked ? 'Remove bookmark' : 'Bookmark current verse',
                icon: Icon(marked ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () {
                  final added = _state.toggleBookmark(
                    surah.number,
                    _currentVerse,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 1),
                      content: Text(
                        added
                            ? 'Bookmarked ${surah.number}:$_currentVerse'
                            : 'Bookmark removed',
                      ),
                    ),
                  );
                },
              );
            },
          ),
          ListenableBuilder(
            listenable: RecitationService.instance,
            builder: (context, _) {
              final r = RecitationService.instance;
              final mine = r.surah == surah.number && r.isActive;
              return IconButton(
                tooltip: mine ? 'Stop recitation' : 'Play whole surah',
                icon: Icon(
                  mine ? Icons.stop_circle_outlined : Icons.headphones,
                ),
                onPressed: () => mine
                    ? r.stop()
                    : r.playSurah(surah.number, surah.verses.length),
              );
            },
          ),
          IconButton(
            tooltip: 'Reading settings',
            icon: const Icon(Icons.tune),
            onPressed: _showSettings,
          ),
        ],
      ),
      bottomNavigationBar: _PlayerBar(
        surah: surah,
        currentVerse: () => _currentVerse,
        scrollListenable: _positionsListener.itemPositions,
      ),
      body: ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          return ScrollablePositionedList.builder(
            itemScrollController: _scrollController,
            itemPositionsListener: _positionsListener,
            initialScrollIndex: startIndex,
            itemCount: surah.verses.length + 1,
            itemBuilder: (context, index) => Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: index == 0
                    ? _SurahHeader(surah: surah)
                    : _VerseTile(
                        surah: surah,
                        verse: surah.verses[index - 1],
                        state: _state,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlayerBar extends StatelessWidget {
  final Surah surah;
  final int Function() currentVerse;
  final Listenable scrollListenable;
  const _PlayerBar({
    required this.surah,
    required this.currentVerse,
    required this.scrollListenable,
  });

  @override
  Widget build(BuildContext context) {
    final total = surah.verses.length;
    return ListenableBuilder(
      listenable: Listenable.merge([
        RecitationService.instance,
        scrollListenable,
      ]),
      builder: (context, _) {
        final r = RecitationService.instance;
        final mine = r.surah == surah.number && r.verse != null;
        final verse = mine ? r.verse! : currentVerse().clamp(1, total).toInt();
        final playing = mine && r.playing;

        void playVerse(int v) =>
            r.toggleVerse(surah.number, v.clamp(1, total).toInt(), total);

        return Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 8,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'Ayah $verse',
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : verse / total,
                            minHeight: 5,
                            color: AppColors.emerald,
                            backgroundColor: AppColors.border,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$total',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Previous verse',
                        iconSize: 30,
                        color: AppColors.emerald,
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: verse > 1
                            ? () => playVerse(verse - 1)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: const BoxDecoration(
                          color: AppColors.emerald,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          tooltip: playing ? 'Pause' : 'Play',
                          iconSize: 34,
                          color: Colors.white,
                          icon: Icon(
                            r.loading && mine
                                ? Icons.hourglass_top
                                : playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          onPressed: () => playVerse(verse),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Next verse',
                        iconSize: 30,
                        color: AppColors.emerald,
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: verse < total
                            ? () => playVerse(verse + 1)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SurahHeader extends StatelessWidget {
  final Surah surah;
  const _SurahHeader({required this.surah});

  @override
  Widget build(BuildContext context) {
    // Surah 1 includes the Bismillah as its first verse, and Surah 9 has
    // none, so the separate Bismillah line is shown for the other 112.
    final showBismillah = surah.number != 1 && surah.number != 9;
    final bismillah = QuranRepository.instance.bismillah;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.emerald,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.gold, width: 1.4),
      ),
      child: Column(
        children: [
          Text(
            surah.arabicName,
            style: const TextStyle(
              fontFamily: 'AmiriQuran',
              fontSize: 36,
              color: AppColors.goldSoft,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${surah.transliteration} • ${surah.englishMeaning}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            '${surah.revelationLabel} • ${surah.totalVerses} verses',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
          ),
          if (showBismillah && bismillah != null) ...[
            const SizedBox(height: 12),
            Text(
              bismillah,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 28,
                height: 1.8,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VerseTile extends StatelessWidget {
  final Surah surah;
  final Verse verse;
  final UserStateService state;

  const _VerseTile({
    required this.surah,
    required this.verse,
    required this.state,
  });

  Widget _translationBox(BuildContext context, String label, Widget text) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10, right: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            text,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bookmarked = state.isBookmarked(surah.number, verse.number);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StarBadge(label: '${verse.number}', size: 34),
              Text(
                '  ${surah.number}:${verse.number}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const Spacer(),
              ListenableBuilder(
                listenable: RecitationService.instance,
                builder: (context, _) {
                  final r = RecitationService.instance;
                  final active = r.isCurrent(surah.number, verse.number);
                  final IconData icon = !active
                      ? Icons.play_circle_outline
                      : r.loading
                      ? Icons.hourglass_top
                      : r.playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled;
                  return IconButton(
                    tooltip: active && r.playing ? 'Pause' : 'Listen',
                    color: active ? scheme.primary : null,
                    icon: Icon(icon),
                    onPressed: () => r.toggleVerse(
                      surah.number,
                      verse.number,
                      surah.verses.length,
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
                icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () {
                  final added = state.toggleBookmark(
                    surah.number,
                    verse.number,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 1),
                      content: Text(
                        added ? 'Bookmark added' : 'Bookmark removed',
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Copy verse',
                icon: const Icon(Icons.copy_outlined),
                onPressed: () async {
                  final buffer = StringBuffer()
                    ..writeln(verse.arabic)
                    ..writeln();
                  if (state.showEnglish) buffer.writeln(verse.english);
                  if (state.showUrdu) buffer.writeln(verse.urdu);
                  buffer.write(
                    '— Quran ${surah.number}:${verse.number} '
                    '(${surah.transliteration})',
                  );
                  await Clipboard.setData(
                    ClipboardData(text: buffer.toString()),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      duration: Duration(seconds: 1),
                      content: Text('Verse copied'),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              verse.arabic,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: state.arabicFontSize,
                height: 2.0,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (state.showEnglish)
            _translationBox(
              context,
              'Translation (English)',
              Text(
                verse.english,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.5,
                  color: scheme.onSurface,
                ),
              ),
            ),
          if (state.showUrdu)
            _translationBox(
              context,
              'Translation (Urdu)',
              Text(
                verse.urdu,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'NotoNastaliqUrdu',
                  fontSize: 17,
                  height: 2.2,
                  color: scheme.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

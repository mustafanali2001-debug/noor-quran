import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/quran_models.dart';
import '../services/audio_service.dart';
import '../services/database_service.dart';
import '../services/quran_api_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class SurahReaderScreen extends StatefulWidget {
  final SurahMeta surah;
  final int? initialAyahNumber;

  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.initialAyahNumber,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  List<AyahModel> _ayahs = [];
  Set<int> _bookmarkedAyahs = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSurah();
  }

  Future<void> _loadSurah() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ayahs = await QuranApiService.fetchSurahAyahs(widget.surah.number);
      final bookmarks = await DatabaseService.instance.getBookmarks();
      final set = {
        for (final b in bookmarks)
          if (b.surahNumber == widget.surah.number) b.ayahNumber
      };
      if (!mounted) return;
      setState(() {
        _ayahs = ayahs;
        _bookmarkedAyahs = set;
        _loading = false;
      });
      await SettingsService.instance.saveLastRead(
        widget.surah.number,
        sanitizeArabicHeader(widget.surah.name),
        widget.initialAyahNumber ?? 1,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل السورة. تأكد من الاتصال بالإنترنت لحفظها أوفلاين.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleBookmark(AyahModel ayah) async {
    final added = await DatabaseService.instance.toggleBookmark(
      BookmarkModel(
        surahNumber: widget.surah.number,
        surahName: sanitizeArabicHeader(widget.surah.name),
        ayahNumber: ayah.numberInSurah,
        globalNumber: ayah.globalNumber,
        text: ayah.text,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    if (!mounted) return;
    setState(() {
      if (added) {
        _bookmarkedAyahs.add(ayah.numberInSurah);
      } else {
        _bookmarkedAyahs.remove(ayah.numberInSurah);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(added ? 'تم حفظ الآية في المرجعيات' : 'تمت إزالة المرجعية'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openTafsirSheet(AyahModel ayah, int index) {
    final settings = SettingsService.instance;
    final colors = AppThemeColors.of(settings.themeMode);
    final isBm = _bookmarkedAyahs.contains(ayah.numberInSurah);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surfaceBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.58,
        maxChildSize: 0.88,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(
            controller: scrollCtrl,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'التفسير الميسّر — آية ${toArabicDigits(ayah.numberInSurah)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.subtleBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${ayah.text} ﴿${toArabicDigits(ayah.numberInSurah)}﴾',
                  textAlign: TextAlign.center,
                  style: quranTextStyle(settings.fontSize, colors.textPrimary),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'التفسير:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colors.gold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                ayah.tafsir,
                style: const TextStyle(fontSize: 16, height: 1.8),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      QuranAudioService.instance.playAyah(
                        surahAyahs: _ayahs,
                        surahName: sanitizeArabicHeader(widget.surah.name),
                        index: index,
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('استماع للآية'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      _toggleBookmark(ayah);
                      Navigator.pop(ctx);
                    },
                    icon: Icon(isBm ? Icons.bookmark : Icons.bookmark_border),
                    label: Text(isBm ? 'إزالة المرجعية' : 'حفظ مرجعية'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(
                          text:
                              '${ayah.text} ﴿${toArabicDigits(ayah.numberInSurah)}﴾\nالتفسير الميسّر: ${ayah.tafsir}',
                        ),
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ الآية والتفسير')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('نسخ'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDisplaySettings() {
    final settings = SettingsService.instance;
    final colors = AppThemeColors.of(settings.themeMode);

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surfaceBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AnimatedBuilder(
        animation: settings,
        builder: (ctx, __) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('إعدادات القراءة والتلاوة',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('حجم الخط:'),
                  Expanded(
                    child: Slider(
                      min: 20,
                      max: 40,
                      divisions: 10,
                      value: settings.fontSize,
                      onChanged: (v) => settings.setFontSize(v),
                    ),
                  ),
                  Text('${settings.fontSize.round()}'),
                ],
              ),
              const SizedBox(height: 8),
              const Text('سمة القراءة:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<AppThemeMode>(
                segments: const [
                  ButtonSegment(value: AppThemeMode.mushaf, label: Text('مصحف')),
                  ButtonSegment(value: AppThemeMode.light, label: Text('نهاري')),
                  ButtonSegment(value: AppThemeMode.dark, label: Text('ليلي')),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
              const SizedBox(height: 14),
              const Text('القارئ:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: settings.reciter,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: SettingsService.reciters.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) settings.setReciter(val);
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    final audio = QuranAudioService.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([settings, audio]),
      builder: (context, _) {
        final colors = AppThemeColors.of(settings.themeMode);
        final surahName = sanitizeArabicHeader(widget.surah.name);

        return Scaffold(
          appBar: AppBar(
            title: Text(surahName, style: const TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                tooltip: settings.isMushafMode ? 'عرض الآيات' : 'عرض المصحف',
                icon: Icon(
                  settings.isMushafMode
                      ? Icons.view_agenda_outlined
                      : Icons.menu_book_rounded,
                ),
                onPressed: () => settings.setMushafMode(!settings.isMushafMode),
              ),
              IconButton(
                tooltip: 'إعدادات الخط والسمة',
                icon: const Icon(Icons.tune_rounded),
                onPressed: _openDisplaySettings,
              ),
            ],
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _loadSurah,
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            children: [
                              _buildSurahBanner(colors, surahName),
                              const SizedBox(height: 14),
                              if (settings.isMushafMode)
                                _buildMushafView(colors, settings, audio)
                              else
                                ...List.generate(
                                  _ayahs.length,
                                  (i) => _buildAyahCard(
                                    _ayahs[i],
                                    i,
                                    colors,
                                    settings,
                                    audio,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _buildAudioBar(colors, audio),
                      ],
                    ),
        );
      },
    );
  }

  Widget _buildSurahBanner(AppThemeColors colors, String surahName) {
    final rev = widget.surah.revelationType == 'Meccan' ? 'مكية' : 'مدنية';
    final showBismillah = widget.surah.number != 1 && widget.surah.number != 9;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: colors.goldSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$rev · ${toArabicDigits(widget.surah.numberOfAyahs)} آيات · محفوظة أوفلاين',
                style: TextStyle(
                  color: colors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              surahName,
              style: quranTextStyle(30, colors.textPrimary),
            ),
            if (showBismillah) ...[
              Divider(height: 20, color: colors.border),
              Text(
                'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                style: quranTextStyle(24, colors.accent),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    if (_ayahs.isNotEmpty) {
                      QuranAudioService.instance.playAyah(
                        surahAyahs: _ayahs,
                        surahName: surahName,
                        index: 0,
                      );
                    }
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('استماع للسورة'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await SettingsService.instance.addWird(_ayahs.length);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تمت إضافة ${toArabicDigits(_ayahs.length)} آيات لوردك اليومي',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('احتساب للورد'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMushafView(
    AppThemeColors colors,
    SettingsService settings,
    QuranAudioService audio,
  ) {
    final spans = <InlineSpan>[];
    for (var i = 0; i < _ayahs.length; i++) {
      final ayah = _ayahs[i];
      final isCurrent = audio.currentAyah?.globalNumber == ayah.globalNumber;
      spans.add(
        TextSpan(
          text: '${ayah.text} ',
          style: quranTextStyle(settings.fontSize, colors.textPrimary).copyWith(
            backgroundColor: isCurrent ? colors.ayahHighlight : null,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _openTafsirSheet(ayah, i),
        ),
      );
      spans.add(
        TextSpan(
          text: '﴿${toArabicDigits(ayah.numberInSurah)}﴾ ',
          style: quranTextStyle(settings.fontSize * 0.78, colors.gold),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            RichText(
              textAlign: TextAlign.justify,
              text: TextSpan(children: spans),
            ),
            const SizedBox(height: 16),
            Text(
              'اضغط على أي آية لقراءة التفسير الميسّر أو الاستماع لها',
              style: TextStyle(fontSize: 12, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAyahCard(
    AyahModel ayah,
    int index,
    AppThemeColors colors,
    SettingsService settings,
    QuranAudioService audio,
  ) {
    final isCurrent = audio.currentAyah?.globalNumber == ayah.globalNumber;
    final isBm = _bookmarkedAyahs.contains(ayah.numberInSurah);

    return Card(
      color: isCurrent ? colors.ayahHighlight : colors.surfaceBg,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: isCurrent ? colors.accent : colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.goldSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'آية ${toArabicDigits(ayah.numberInSurah)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colors.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'الجزء ${toArabicDigits(ayah.juz)}',
                  style: TextStyle(fontSize: 11, color: colors.textSecondary),
                ),
                const Spacer(),
                IconButton(
                  iconSize: 20,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'تشغيل الآية',
                  icon: Icon(
                    isCurrent && audio.isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_outline_rounded,
                    color: colors.accent,
                  ),
                  onPressed: () => audio.playAyah(
                    surahAyahs: _ayahs,
                    surahName: sanitizeArabicHeader(widget.surah.name),
                    index: index,
                  ),
                ),
                IconButton(
                  iconSize: 20,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'التفسير الميسّر',
                  icon: Icon(Icons.menu_book_outlined, color: colors.gold),
                  onPressed: () => _openTafsirSheet(ayah, index),
                ),
                IconButton(
                  iconSize: 20,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'حفظ مرجعية',
                  icon: Icon(
                    isBm ? Icons.bookmark : Icons.bookmark_border,
                    color: isBm ? colors.gold : colors.textSecondary,
                  ),
                  onPressed: () => _toggleBookmark(ayah),
                ),
              ],
            ),
            Divider(height: 16, color: colors.border),
            Text(
              '${ayah.text} ﴿${toArabicDigits(ayah.numberInSurah)}﴾',
              textAlign: TextAlign.right,
              style: quranTextStyle(settings.fontSize, colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioBar(AppThemeColors colors, QuranAudioService audio) {
    final current = audio.currentAyah;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceBg,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    current != null
                        ? '${audio.currentSurahName} — آية ${toArabicDigits(current.numberInSurah)}'
                        : 'اضغط على أي آية للاستماع',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    SettingsService.reciters[SettingsService.instance.reciter] ?? '',
                    style: TextStyle(fontSize: 11, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: audio.cycleRepeatOption,
              child: Text(audio.repeatLabel, style: const TextStyle(fontSize: 11)),
            ),
            IconButton(
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: audio.playPrevious,
            ),
            CircleAvatar(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              child: IconButton(
                icon: Icon(audio.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: () {
                  if (current == null && _ayahs.isNotEmpty) {
                    audio.playAyah(
                      surahAyahs: _ayahs,
                      surahName: sanitizeArabicHeader(widget.surah.name),
                      index: 0,
                    );
                  } else {
                    audio.togglePlayPause();
                  }
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.skip_previous_rounded),
              onPressed: audio.playNext,
            ),
          ],
        ),
      ),
    );
  }
}

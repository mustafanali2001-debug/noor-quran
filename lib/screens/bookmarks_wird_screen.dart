import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../services/database_service.dart';
import '../services/quran_api_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'surah_reader_screen.dart';

class BookmarksWirdScreen extends StatefulWidget {
  const BookmarksWirdScreen({super.key});

  @override
  State<BookmarksWirdScreen> createState() => _BookmarksWirdScreenState();
}

class _BookmarksWirdScreenState extends State<BookmarksWirdScreen> {
  List<BookmarkModel> _bookmarks = [];
  List<SearchMatchModel> _searchResults = [];
  bool _searching = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    final list = await DatabaseService.instance.getBookmarks();
    if (!mounted) return;
    setState(() => _bookmarks = list);
  }

  Future<void> _runSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() => _searching = true);
    try {
      final matches = await QuranApiService.searchQuran(q);
      if (!mounted) return;
      setState(() {
        _searchResults = matches;
        _searching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _searching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إتمام البحث، تحقق من الإنترنت')),
      );
    }
  }

  Future<void> _jumpTo(int surahNumber, int ayahNumber) async {
    final surahs = await QuranApiService.fetchAllSurahs();
    final found = surahs.where((s) => s.number == surahNumber);
    if (found.isEmpty || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(
          surah: found.first,
          initialAyahNumber: ayahNumber,
        ),
      ),
    );
    _loadBookmarks();
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final colors = AppThemeColors.of(settings.themeMode);
        final pct = (settings.wirdCount / settings.wirdGoal).clamp(0.0, 1.0);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Daily Wird Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('متتبع الورد اليومي',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(
                          '${toArabicDigits((pct * 100).round())}%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colors.gold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${toArabicDigits(settings.wirdCount)} / ${toArabicDigits(settings.wirdGoal)} آية اليوم',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 10,
                        backgroundColor: colors.subtleBg,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('+ ٥ آيات'),
                          onPressed: () => settings.addWird(5),
                        ),
                        ActionChip(
                          label: const Text('+ ١٠ آيات'),
                          onPressed: () => settings.addWird(10),
                        ),
                        ActionChip(
                          label: const Text('+ ٢٠ آية'),
                          onPressed: () => settings.addWird(20),
                        ),
                        ActionChip(
                          label: const Text('تصفير اليوم'),
                          onPressed: settings.resetWird,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Quran Global Search
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('البحث في آيات القرآن الكريم',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onSubmitted: (_) => _runSearch(),
                            decoration: InputDecoration(
                              hintText: 'اكتب كلمة للبحث (مثال: الصبر)...',
                              filled: true,
                              fillColor: colors.subtleBg,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _runSearch,
                          child: const Text('بحث'),
                        ),
                      ],
                    ),
                    if (_searching)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (!_searching && _searchResults.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ..._searchResults.take(10).map(
                            (m) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                m.text,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: quranTextStyle(19, colors.textPrimary),
                              ),
                              subtitle: Text(
                                '${sanitizeArabicHeader(m.surahName)} · آية ${toArabicDigits(m.numberInSurah)}',
                                style: TextStyle(color: colors.gold, fontSize: 12),
                              ),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                              onTap: () => _jumpTo(m.surahNumber, m.numberInSurah),
                            ),
                          ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Saved Bookmarks
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'العلامات المرجعية (${toArabicDigits(_bookmarks.length)})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                if (_bookmarks.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await DatabaseService.instance.clearAllBookmarks();
                      _loadBookmarks();
                    },
                    child: const Text('حذف الكل'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (_bookmarks.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'لا توجد علامات مرجعية محفوظة بعد.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.textSecondary),
                  ),
                ),
              )
            else
              ..._bookmarks.map(
                (b) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: () => _jumpTo(b.surahNumber, b.ayahNumber),
                    title: Text(
                      b.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: quranTextStyle(20, colors.textPrimary),
                    ),
                    subtitle: Text(
                      '${b.surahName} · آية ${toArabicDigits(b.ayahNumber)}',
                      style: TextStyle(color: colors.gold, fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        await DatabaseService.instance.toggleBookmark(b);
                        _loadBookmarks();
                      },
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

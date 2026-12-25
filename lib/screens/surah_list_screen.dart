import 'package:flutter/material.dart';
import '../models/quran_models.dart';
import '../services/database_service.dart';
import '../services/quran_api_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'surah_reader_screen.dart';

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  List<SurahMeta> _surahs = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  String _filter = 'all'; // all | Meccan | Medinan | offline
  int? _downloadingSurah;

  @override
  void initState() {
    super.initState();
    _loadSurahs();
  }

  Future<void> _loadSurahs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await QuranApiService.fetchAllSurahs();
      if (!mounted) return;
      setState(() {
        _surahs = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _downloadSurahOffline(SurahMeta surah) async {
    setState(() => _downloadingSurah = surah.number);
    try {
      await QuranApiService.fetchSurahAyahs(surah.number);
      final refreshed = await DatabaseService.instance.getCachedSurahs();
      if (!mounted) return;
      setState(() {
        _surahs = refreshed;
        _downloadingSurah = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم حفظ ${sanitizeArabicHeader(surah.name)} للعمل بدون إنترنت',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _downloadingSurah = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحميل السورة، تحقق من الإنترنت')),
      );
    }
  }

  List<SurahMeta> get _filteredSurahs {
    final norm = normalizeArabic(_query);
    return _surahs.where((s) {
      if (_filter == 'Meccan' && s.revelationType != 'Meccan') return false;
      if (_filter == 'Medinan' && s.revelationType != 'Medinan') return false;
      if (_filter == 'offline' && !s.isDownloaded) return false;
      if (norm.isEmpty) return true;
      return normalizeArabic(s.name).contains(norm) ||
          s.number.toString() == norm ||
          s.englishName.toLowerCase().contains(norm);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final colors = AppThemeColors.of(settings.themeMode);
        final filtered = _filteredSurahs;
        final offlineCount = _surahs.where((s) => s.isDownloaded).length;

        return Column(
          children: [
            if (settings.hasLastRead)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Card(
                  color: colors.accentSoft,
                  child: ListTile(
                    leading: Icon(Icons.bookmark_added_rounded, color: colors.accent),
                    title: const Text('متابعة القراءة',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(
                      '${settings.lastSurahName} — آية ${toArabicDigits(settings.lastAyahNumber)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: FilledButton(
                      onPressed: () {
                        final match = _surahs.where(
                          (s) => s.number == settings.lastSurahNumber,
                        );
                        if (match.isNotEmpty) {
                          _openSurah(match.first, settings.lastAyahNumber);
                        }
                      },
                      child: const Text('فتح'),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة أو رقمها...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: colors.subtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _chip('الكل', 'all', colors),
                  const SizedBox(width: 6),
                  _chip('مكية', 'Meccan', colors),
                  const SizedBox(width: 6),
                  _chip('مدنية', 'Medinan', colors),
                  const SizedBox(width: 6),
                  _chip('محفوظة أوفلاين (${toArabicDigits(offlineCount)})', 'offline', colors),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 10),
                              FilledButton(
                                onPressed: _loadSurahs,
                                child: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final s = filtered[idx];
                            final rev = s.revelationType == 'Meccan' ? 'مكية' : 'مدنية';
                            final isDl = _downloadingSurah == s.number;

                            return Card(
                              child: ListTile(
                                onTap: () => _openSurah(s, null),
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colors.accentSoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    toArabicDigits(s.number),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: colors.accent,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  sanitizeArabicHeader(s.name),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Text(
                                  '$rev · ${toArabicDigits(s.numberOfAyahs)} آية',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.textSecondary,
                                  ),
                                ),
                                trailing: isDl
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : s.isDownloaded
                                        ? Icon(
                                            Icons.offline_pin_rounded,
                                            color: colors.accent,
                                          )
                                        : IconButton(
                                            tooltip: 'حفظ بدون إنترنت',
                                            icon: Icon(
                                              Icons.download_for_offline_outlined,
                                              color: colors.textSecondary,
                                            ),
                                            onPressed: () => _downloadSurahOffline(s),
                                          ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _chip(String label, String value, AppThemeColors colors) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: colors.accentSoft,
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Future<void> _openSurah(SurahMeta surah, int? ayahNum) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(
          surah: surah,
          initialAyahNumber: ayahNum,
        ),
      ),
    );
    final refreshed = await DatabaseService.instance.getCachedSurahs();
    if (mounted && refreshed.isNotEmpty) {
      setState(() => _surahs = refreshed);
    }
  }
}

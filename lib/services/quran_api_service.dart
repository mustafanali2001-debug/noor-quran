import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/quran_models.dart';
import '../theme/app_theme.dart';
import 'database_service.dart';

class QuranApiService {
  static const String _apiBase = 'https://api.alquran.cloud/v1';

  static Future<List<SurahMeta>> fetchAllSurahs({bool forceNetwork = false}) async {
    final db = DatabaseService.instance;
    final cached = await db.getCachedSurahs();
    if (cached.length == 114 && !forceNetwork) {
      return cached;
    }

    try {
      final res = await http
          .get(Uri.parse('$_apiBase/surah'))
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final jsonBody = jsonDecode(res.body) as Map<String, dynamic>;
        final data = jsonBody['data'] as List<dynamic>;
        final surahs = data
            .map((e) => SurahMeta.fromApi(e as Map<String, dynamic>))
            .toList();
        await db.saveSurahList(surahs);
        return await db.getCachedSurahs();
      }
    } catch (_) {
      if (cached.isNotEmpty) return cached;
    }

    if (cached.isNotEmpty) return cached;
    throw Exception('تعذر تحميل فهرس السور. يرجى التحقق من اتصال الإنترنت.');
  }

  static String _stripBismillah(String text, int surahNum, int ayahNumInSurah) {
    if (surahNum == 1 || surahNum == 9 || ayahNumInSurah != 1) return text;
    final words = text.split(RegExp(r'\s+'));
    if (words.length > 4 &&
        normalizeArabic(words.take(4).join(' ')) == 'بسم الله الرحمن الرحيم') {
      return words.skip(4).join(' ').trim();
    }
    return text;
  }

  static Future<List<AyahModel>> fetchSurahAyahs(
    int surahNumber, {
    bool forceNetwork = false,
  }) async {
    final db = DatabaseService.instance;
    if (!forceNetwork) {
      final cached = await db.getCachedAyahs(surahNumber);
      if (cached.isNotEmpty) return cached;
    }

    final url = Uri.parse(
      '$_apiBase/surah/$surahNumber/editions/quran-uthmani,ar.muyassar',
    );
    final res = await http.get(url).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('تعذر جلب السورة من الخادم (${res.statusCode}).');
    }

    final jsonBody = jsonDecode(res.body) as Map<String, dynamic>;
    final data = jsonBody['data'] as List<dynamic>;
    final uthmaniAyahs = (data[0]['ayahs'] as List<dynamic>);
    final tafsirAyahs = (data[1]['ayahs'] as List<dynamic>);

    final combined = <AyahModel>[];
    for (var i = 0; i < uthmaniAyahs.length; i++) {
      final u = uthmaniAyahs[i] as Map<String, dynamic>;
      final t = tafsirAyahs[i] as Map<String, dynamic>;
      final numInSurah = u['numberInSurah'] as int;
      combined.add(
        AyahModel(
          globalNumber: u['number'] as int,
          surahNumber: surahNumber,
          numberInSurah: numInSurah,
          text: _stripBismillah(u['text'] as String, surahNumber, numInSurah),
          tafsir: (t['text'] as String?) ?? 'التفسير غير متوفر لهذه الآية.',
          juz: (u['juz'] as int?) ?? 1,
          page: (u['page'] as int?) ?? 1,
        ),
      );
    }

    await db.saveSurahAyahs(surahNumber, combined);
    return combined;
  }

  static Future<List<SearchMatchModel>> searchQuran(String query) async {
    final encoded = Uri.encodeComponent(query.trim());
    final url = Uri.parse('$_apiBase/search/$encoded/all/quran-simple-clean');
    final res = await http.get(url).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      return [];
    }

    final jsonBody = jsonDecode(res.body) as Map<String, dynamic>;
    final data = jsonBody['data'] as Map<String, dynamic>?;
    final matches = (data?['matches'] as List<dynamic>?) ?? [];
    return matches.take(35).map((item) {
      final m = item as Map<String, dynamic>;
      final surah = m['surah'] as Map<String, dynamic>;
      return SearchMatchModel(
        surahNumber: surah['number'] as int,
        surahName: surah['name'] as String,
        numberInSurah: m['numberInSurah'] as int,
        text: m['text'] as String,
      );
    }).toList();
  }
}

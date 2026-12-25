import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

class SettingsService extends ChangeNotifier {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const Map<String, String> reciters = {
    'ar.alafasy': 'مشاري راشد العفاسي',
    'ar.husary': 'محمود خليل الحصري',
    'ar.minshawi': 'محمد صديق المنشاوي',
    'ar.abdulbasitmurattal': 'عبد الباسط عبد الصمد',
  };

  AppThemeMode themeMode = AppThemeMode.mushaf;
  double fontSize = 26;
  bool isMushafMode = false;
  String reciter = 'ar.alafasy';

  int lastSurahNumber = 1;
  String lastSurahName = 'سورة الفاتحة';
  int lastAyahNumber = 1;
  bool hasLastRead = false;

  int wirdGoal = 20;
  int wirdCount = 0;
  String wirdDate = '';

  int tasbihCount = 0;
  int tasbihTotal = 0;
  int tasbihPhraseIndex = 0;

  String calcMethod = 'umm_al_qura';

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt('theme_mode') ?? 0;
    themeMode = AppThemeMode.values[themeIndex.clamp(0, AppThemeMode.values.length - 1)];
    fontSize = (prefs.getDouble('font_size') ?? 26).clamp(20, 42);
    isMushafMode = prefs.getBool('mushaf_mode') ?? false;
    reciter = prefs.getString('reciter') ?? 'ar.alafasy';
    if (!reciters.containsKey(reciter)) reciter = 'ar.alafasy';

    hasLastRead = prefs.getBool('has_last_read') ?? false;
    lastSurahNumber = prefs.getInt('last_surah_num') ?? 1;
    lastSurahName = prefs.getString('last_surah_name') ?? 'سورة الفاتحة';
    lastAyahNumber = prefs.getInt('last_ayah_num') ?? 1;

    wirdGoal = (prefs.getInt('wird_goal') ?? 20).clamp(5, 500);
    wirdDate = prefs.getString('wird_date') ?? _today;
    wirdCount = wirdDate == _today ? (prefs.getInt('wird_count') ?? 0) : 0;

    tasbihCount = prefs.getInt('tasbih_count') ?? 0;
    tasbihTotal = prefs.getInt('tasbih_total') ?? 0;
    tasbihPhraseIndex = prefs.getInt('tasbih_phrase_idx') ?? 0;
    calcMethod = prefs.getString('calc_method') ?? 'umm_al_qura';
    notifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_mode', mode.index);
  }

  Future<void> setFontSize(double size) async {
    fontSize = size.clamp(20, 42);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('font_size', fontSize);
  }

  Future<void> setMushafMode(bool mushaf) async {
    isMushafMode = mushaf;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('mushaf_mode', mushaf);
  }

  Future<void> setReciter(String code) async {
    if (!reciters.containsKey(code)) return;
    reciter = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('reciter', code);
  }

  Future<void> saveLastRead(int surahNum, String surahName, int ayahNum) async {
    hasLastRead = true;
    lastSurahNumber = surahNum;
    lastSurahName = surahName;
    lastAyahNumber = ayahNum;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_last_read', true);
    await prefs.setInt('last_surah_num', surahNum);
    await prefs.setString('last_surah_name', surahName);
    await prefs.setInt('last_ayah_num', ayahNum);
  }

  Future<void> addWird(int ayahs) async {
    if (wirdDate != _today) {
      wirdDate = _today;
      wirdCount = 0;
    }
    wirdCount += ayahs;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wird_date', _today);
    await prefs.setInt('wird_count', wirdCount);
  }

  Future<void> resetWird() async {
    wirdDate = _today;
    wirdCount = 0;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('wird_date', _today);
    await prefs.setInt('wird_count', 0);
  }

  Future<void> setWirdGoal(int goal) async {
    wirdGoal = goal.clamp(5, 500);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('wird_goal', wirdGoal);
  }

  Future<void> incrementTasbih() async {
    tasbihCount += 1;
    tasbihTotal += 1;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count', tasbihCount);
    await prefs.setInt('tasbih_total', tasbihTotal);
  }

  Future<void> resetTasbihSession() async {
    tasbihCount = 0;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count', 0);
  }

  Future<void> setTasbihPhrase(int idx) async {
    tasbihPhraseIndex = idx;
    tasbihCount = 0;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_phrase_idx', idx);
    await prefs.setInt('tasbih_count', 0);
  }

  Future<void> setCalcMethod(String method) async {
    calcMethod = method;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('calc_method', method);
  }
}
